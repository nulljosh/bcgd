import SwiftUI
import UniformTypeIdentifiers

// MARK: - Dashboard

struct DashboardView: View {
    @Environment(Store.self) private var store
    @AppStorage("reorderEmail") private var reorderEmail = ""
    @State private var editing: Part?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    LazyVGrid(columns: Grid.stats, spacing: 12) {
                        StatTile(label: "Parts in stock", value: store.parts.reduce(0) { $0 + $1.quantity }, symbol: "shippingbox")
                        StatTile(label: "Low stock", value: store.lowStockParts.count, symbol: "exclamationmark.triangle", alert: !store.lowStockParts.isEmpty)
                        StatTile(label: "Open jobs", value: store.jobs.filter { $0.status != .paid }.count, symbol: "list.clipboard")
                        StatTile(label: "Jobs paid", value: store.jobs.filter { $0.status == .paid }.count, symbol: "checkmark.circle")
                    }
                    Shelf("New bookings", symbol: JobStatus.lead.symbol) {
                        if store.newLeads.isEmpty {
                            EmptyTile(symbol: "tray", text: "No new bookings from the website or the app")
                        } else {
                            // Redrawn each minute so "2 minutes ago" stays true.
                            TimelineView(.everyMinute) { _ in
                                LazyVGrid(columns: Grid.cards, spacing: 12) {
                                    ForEach(store.newLeads.prefix(4)) { job in
                                        NavigationLink(value: job.id) {
                                            JobCard(job: job, age: "Came in " + job.created.formatted(.relative(presentation: .named)))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            if store.newLeads.count > 4 {
                                Text("\(store.newLeads.count - 4) more on the Jobs board").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    Shelf("Next 7 days", symbol: "calendar") {
                        if store.weekAhead.isEmpty {
                            EmptyTile(symbol: "calendar", text: "Nothing scheduled this week")
                        } else {
                            RowCard(store.weekAhead) { job in
                                NavigationLink(value: job.id) {
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(job.customer).font(.body.weight(.medium)).foregroundStyle(Color.primary).lineLimit(1)
                                            if !job.address.isEmpty { Text(job.address).font(.footnote).foregroundStyle(.secondary).lineLimit(1) }
                                        }
                                        Spacer()
                                        if let when = job.scheduled {
                                            Text(when.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                                                .font(.footnote).monospacedDigit().foregroundStyle(.secondary)
                                                .fixedSize()
                                        }
                                    }
                                    .padding(.vertical, 12)
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Shelf("Pipeline", symbol: "chart.bar") { PipelineBar(jobs: store.jobs) }
                    if !store.lowStockParts.isEmpty {
                        Shelf("Low stock", symbol: "exclamationmark.triangle") {
                            LazyVGrid(columns: Grid.tiles, spacing: 12) {
                                ForEach(store.lowStockParts) { PartTile(part: $0) { editing = $0 } }
                            }
                            if let url = store.reorderURL(to: reorderEmail) {
                                Link(destination: url) { Label("Email a reorder", systemImage: "envelope") }
                                    .buttonStyle(.bordered)
                                    .buttonBorderShape(.capsule)
                            }
                        }
                    }
                    if let value = store.stockValueCents {
                        Shelf("On the shelf", symbol: "dollarsign.circle") {
                            HStack {
                                Text("Stock value at cost")
                                Spacer()
                                Text("$" + (Double(value) / 100).formatted(.number.grouping(.automatic).precision(.fractionLength(2))))
                                    .font(.body.weight(.semibold)).monospacedDigit()
                            }
                            .cardBackground()
                            if store.unpricedParts > 0 {
                                Text(store.unpricedParts == 1 ? "1 part has no cost yet, so it counts as zero." : "\(store.unpricedParts) parts have no cost yet, so they count as zero.").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if !store.history.isEmpty {
                        Shelf("Recent changes", symbol: "clock.arrow.circlepath") {
                            RowCard(Array(store.history.prefix(5))) { change in
                                HStack(spacing: 12) {
                                    Text((change.delta > 0 ? "+" : "") + "\(change.delta)")
                                        .font(.body.weight(.semibold)).monospacedDigit()
                                        .foregroundStyle(change.delta < 0 ? Color.primary : Color.doorstock)
                                        .frame(minWidth: 36, alignment: .leading)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(change.partName).lineLimit(1)
                                        Text(change.reason).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Spacer()
                                    Text(change.date.formatted(.relative(presentation: .named))).font(.footnote).foregroundStyle(.secondary)
                                        .fixedSize()
                                }
                                .padding(.vertical, 12)
                                .frame(minHeight: 44)
                            }
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            #if DEBUG
            .defaultScrollAnchor(UserDefaults.standard.bool(forKey: "qaBottom") ? .bottom : .top) // screenshots of the lower shelves
            #endif
            .background(Color.page)
            .navigationTitle("Doorstock")
            .navigationDestination(for: UUID.self) { JobDetailView(jobID: $0) }
            .sheet(item: $editing) { PartEditor(part: $0) }
        }
    }
}

/// How many jobs sit at each step, as one bar. A step with nothing in it still shows, so the order reads.
struct PipelineBar: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let jobs: [Job]

    private func count(_ status: JobStatus) -> Int { jobs.filter { $0.status == status }.count }

    var body: some View {
        // Five words side by side stop fitting at the largest text sizes: list them instead.
        if typeSize.isAccessibilitySize {
            VStack(spacing: 8) {
                ForEach(JobStatus.allCases, id: \.self) { status in
                    HStack {
                        Text(status.rawValue)
                        Spacer()
                        Text("\(count(status))").fontWeight(.bold).monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .cardBackground()
        } else {
            bar
        }
    }

    private var bar: some View {
        HStack(alignment: .top, spacing: 4) {
            ForEach(JobStatus.allCases, id: \.self) { status in
                let count = count(status)
                VStack(spacing: 8) {
                    Text("\(count)")
                        .font(.system(size: 22, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundStyle(count == 0 ? Color.secondary : Color.primary)
                    Capsule().fill(count == 0 ? Color.secondary.opacity(0.2) : status == .paid ? Color.secondary : Color.doorstock).frame(height: 6)
                    Text(status.rawValue).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(status.rawValue): \(count)")
            }
        }
        .cardBackground()
    }
}

// MARK: - Inventory

extension Part {
    var symbol: String {
        switch category {
        case "Cables": "cable.connector"
        case "Hardware": "wrench.and.screwdriver"
        case "Openers": "door.garage.open"
        case "Panels": "rectangle.split.1x2"
        case "Rollers": "circle.circle"
        case "Seals": "drop"
        case "Springs": "arrow.up.and.down"
        default: "shippingbox"
        }
    }
}

struct InventoryView: View {
    @Environment(Store.self) private var store
    @Environment(Account.self) private var account
    @State private var search = ""
    @State private var editing: Part?

    private var filtered: [Part] {
        search.isEmpty ? store.parts : store.parts.filter {
            $0.name.localizedCaseInsensitiveContains(search) ||
            $0.category.localizedCaseInsensitiveContains(search) ||
            ($0.specs?.localizedCaseInsensitiveContains(search) ?? false)
        }
    }

    private var categories: [String] { Array(Set(filtered.map(\.category))).sorted() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    ForEach(categories, id: \.self) { category in
                        let parts = filtered.filter { $0.category == category }
                        Shelf(category, symbol: parts[0].symbol) {
                            LazyVGrid(columns: Grid.tiles, spacing: 12) {
                                ForEach(parts) { part in
                                    PartTile(part: part) { editing = $0 }
                                        .contextMenu { if account.isOwner { Button("Delete", systemImage: "trash", role: .destructive) { delete(part) } } }
                                }
                            }
                        }
                    }
                    if categories.isEmpty { EmptyTile(symbol: "magnifyingglass", text: "No parts match") }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .background(Color.page)
            .searchable(text: $search)
            .navigationTitle("Inventory")
            .toolbar {
                ScanButton { editing = $0 }
                Button { editing = Part(name: "", category: "", quantity: 0) } label: { Label("Add part", systemImage: "plus") }
            }
            .sheet(item: $editing) { PartEditor(part: $0) }
        }
    }

    private func delete(_ part: Part) { store.parts.removeAll { $0.id == part.id } }
}

struct PartTile: View {
    @Environment(Store.self) private var store
    let part: Part
    let edit: (Part) -> Void

    var body: some View {
        let low = part.isLowStock
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: part.symbol).font(.title3).foregroundStyle(low ? Color.red : Color.doorstock)
                Spacer()
                if low { Text("Low").font(.caption.weight(.semibold)).foregroundStyle(.red) }
            }
            Text(part.name).font(.subheadline.weight(.medium)).lineLimit(2, reservesSpace: true)
            if let specs = part.specs { Text(specs).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
            HStack(spacing: 8) {
                Text("\(part.quantity)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(low ? Color.red : Color.primary)
                Spacer()
                RoundIcon(symbol: "minus") { store.adjust(part.id, by: -1, reason: "Count") }
                    .disabled(part.quantity == 0)
                RoundIcon(symbol: "plus") { store.adjust(part.id, by: 1, reason: "Count") }
            }
        }
        .cardBackground()
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .onTapGesture { edit(part) }
    }
}

struct PartEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var part: Part
    // Number fields edit as text: a value-format TextField only commits on Return, which a decimal pad lacks.
    @State private var cost: String
    @State private var wire: String
    @State private var diameter: String
    @State private var length: String
    private let opened: Int   // the count when the editor opened, so a crewmate's change meanwhile isn't undone

    init(part: Part) {
        _part = State(initialValue: part)
        _cost = State(initialValue: part.costCents.map(money) ?? "")
        _wire = State(initialValue: part.wire.map(Part.wireText) ?? "")
        _diameter = State(initialValue: part.insideDiameter.map { String(format: "%g", $0) } ?? "")
        _length = State(initialValue: part.length.map { String(format: "%g", $0) } ?? "")
        opened = part.quantity
    }

    private var isNew: Bool { store.part(part.id) == nil }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $part.name)
                    TextField("Category", text: $part.category)
                    Stepper("On the shelf: \(part.quantity)", value: $part.quantity, in: 0...999)
                    Stepper("Low stock at: \(part.lowStockThreshold)", value: $part.lowStockThreshold, in: 0...99)
                    numberField("Cost each", $cost, hint: "0.00")
                }
                if part.isSpring {
                    Section("Spring") {
                        numberField("Wire size", $wire, hint: "inches")
                        numberField("Inside diameter", $diameter, hint: "inches")
                        numberField("Length", $length, hint: "inches")
                        Picker("Wind", selection: $part.wind) {
                            Text("Not set").tag(Wind?.none)
                            Text("Left").tag(Wind?.some(.left))
                            Text("Right").tag(Wind?.some(.right))
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isNew ? "New Part" : "Edit Part")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(); dismiss() }
                        .disabled(part.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func numberField(_ title: String, _ text: Binding<String>, hint: String) -> some View {
        LabeledContent(title) {
            TextField(hint, text: text)
                .multilineTextAlignment(.trailing)
                .decimalKeyboard()
        }
    }

    private func save() {
        if part.category.isEmpty { part.category = "Other" }
        part.costCents = decimal(cost).map { max(0, Int(($0 * 100).rounded())) }
        // Fields stay hidden but kept if the category changes away from springs.
        part.wire = decimal(wire)
        part.insideDiameter = decimal(diameter)
        part.length = decimal(length)
        if let i = store.parts.firstIndex(where: { $0.id == part.id }) {
            // The count moves through adjust so history and the shop's shared count both see it.
            let delta = part.quantity - opened
            var edited = part
            edited.quantity = store.parts[i].quantity
            store.parts[i] = edited
            store.adjust(part.id, by: delta, reason: "Count")
        } else {
            store.parts.append(part)
            store.history.insert(StockChange(partName: part.name, delta: part.quantity, reason: "Added"), at: 0)
        }
    }
}

// MARK: - Jobs

extension JobStatus {
    var symbol: String {
        switch self {
        case .lead: "person.crop.circle.badge.plus"
        case .quote: "doc.text"
        case .scheduled: "calendar"
        case .complete: "checkmark.seal"
        case .paid: "dollarsign.circle"
        }
    }
}

struct JobsView: View {
    @Environment(Store.self) private var store
    @Environment(Account.self) private var account
    @State private var newCustomer = ""
    @State private var adding = false

    var body: some View {
        NavigationStack {
            // ponytail: one board, columns by status; scrolls both ways so it fits a phone too
            ScrollView([.horizontal, .vertical]) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(JobStatus.allCases, id: \.self) { status in
                        let jobs = store.jobs.filter { $0.status == status }
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label(status.rawValue, systemImage: status.symbol).font(.headline)
                                Spacer()
                                Text("\(jobs.count)").font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                            }
                            .padding(.horizontal, 4)
                            ForEach(jobs) { job in
                                NavigationLink(value: job.id) { JobCard(job: job) }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        if account.isOwner { Button("Delete", systemImage: "trash", role: .destructive) { store.jobs.removeAll { $0.id == job.id } } }
                                    }
                            }
                            if jobs.isEmpty { EmptyTile(symbol: status.symbol, text: "None") }
                        }
                        .frame(width: 232)
                    }
                }
                .padding(20)
            }
            // Without this a board shorter than the screen floats in the middle of it.
            .defaultScrollAnchor(.topLeading)
            .background(Color.page)
            .navigationTitle("Jobs")
            .navigationDestination(for: UUID.self) { JobDetailView(jobID: $0) }
            .toolbar {
                Button { adding = true } label: { Label("New job", systemImage: "plus") }
            }
            .alert("New job", isPresented: $adding) {
                TextField("Customer name", text: $newCustomer)
                Button("Add") {
                    let name = newCustomer.trimmingCharacters(in: .whitespaces)
                    if !name.isEmpty { store.jobs.insert(Job(customer: name), at: 0) }
                    newCustomer = ""
                }
                Button("Cancel", role: .cancel) { newCustomer = "" }
            }
        }
    }
}

struct JobCard: View {
    @Environment(Store.self) private var store
    let job: Job
    var showsStatus = false
    var showsRoute = false
    var age: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(job.customer).font(.body.weight(.semibold)).lineLimit(1)
            if showsStatus { StatusPill(status: job.status) }
            if let age { fact("clock", age) }
            if let service = job.service { fact("wrench.and.screwdriver", service) }
            if !job.address.isEmpty { fact("mappin", job.address) }
            if let who = job.assignee.flatMap({ store.crewNames[$0] }) { fact("person", who) }
            if let date = job.scheduled { fact("clock", date.formatted(date: .abbreviated, time: .shortened)) }
            let parts = job.parts.reduce(0) { $0 + $1.quantity }
            if parts > 0 { fact("shippingbox", parts == 1 ? "1 part" : "\(parts) parts") }
            // Call and Route shrink to their icons when the words would push past the card.
            ViewThatFits(in: .horizontal) {
                actions(iconsOnly: false)
                actions(iconsOnly: true)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardBackground()
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func actions(iconsOnly: Bool) -> some View {
        HStack(spacing: 8) {
            if let next = job.status.next {
                Button(next.rawValue, systemImage: "arrow.right") { store.advance(job.id) }
            }
            if let url = job.callURL {
                Link(destination: url) { action("Call", "phone", iconOnly: iconsOnly) }
            }
            if showsRoute, let url = job.routeURL {
                Link(destination: url) { action("Route", "arrow.triangle.turn.up.right.diamond", iconOnly: iconsOnly) }
            }
        }
    }

    @ViewBuilder private func action(_ title: String, _ symbol: String, iconOnly: Bool) -> some View {
        if iconOnly {
            Label(title, systemImage: symbol).labelStyle(.iconOnly)
        } else {
            Label(title, systemImage: symbol)
        }
    }

    private func fact(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
    }
}

struct StatusPill: View {
    let status: JobStatus

    var body: some View {
        let tint = status == .paid ? Color.secondary : Color.doorstock
        Label(status.rawValue, systemImage: status.symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.12), in: Capsule())
    }
}

extension View {
    @ViewBuilder func decimalKeyboard() -> some View {
        #if os(iOS)
        keyboardType(.decimalPad)
        #else
        self
        #endif
    }

    @ViewBuilder func insetList() -> some View {
        #if os(macOS)
        listStyle(.inset(alternatesRowBackgrounds: false))
        #else
        listStyle(.insetGrouped)
        #endif
    }
}

struct JobDetailView: View {
    @Environment(Store.self) private var store
    let jobID: UUID
    @State private var adding: UUID?

    private var index: Int? { store.jobs.firstIndex { $0.id == jobID } }

    var body: some View {
        @Bindable var store = store
        if let i = index {
            Form {
                Section { StatusTrack(status: store.jobs[i].status) }
                Section("Customer") {
                    TextField("Name", text: $store.jobs[i].customer)
                    TextField("Address", text: $store.jobs[i].address)
                    TextField("Notes", text: $store.jobs[i].detail, axis: .vertical)
                    if let phone = store.jobs[i].phone, let url = store.jobs[i].callURL {
                        Link(destination: url) { Label("Call \(phone)", systemImage: "phone") }
                    }
                }
                Section("When") { ScheduleField(date: $store.jobs[i].scheduled) }
                if !store.crewNames.isEmpty {
                    Section {
                        Picker("Assigned to", selection: $store.jobs[i].assignee) {
                            Text("Anyone").tag(String?.none)
                            ForEach(store.crewNames.sorted { $0.value < $1.value }, id: \.key) { Text($0.value).tag(Optional($0.key)) }
                        }
                    } footer: { Text("They see this job first on their Today tab.") }
                }
                Section("Parts") { JobPartsEditor(job: $store.jobs[i]) }
                Section {
                    if let next = store.jobs[i].status.next {
                        Button("Move to \(next.rawValue)") { store.advance(jobID) }
                    }
                } footer: {
                    if !store.jobs[i].stockDeducted && !store.jobs[i].parts.isEmpty {
                        Text("Parts come off the shelf when the job moves to Complete.")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(store.jobs[i].customer)
        } else {
            Text("This job was deleted.").foregroundStyle(.secondary)
        }
    }
}

struct StatusTrack: View {
    let status: JobStatus

    var body: some View {
        let reached = JobStatus.allCases.firstIndex(of: status) ?? 0
        HStack(spacing: 0) {
            ForEach(Array(JobStatus.allCases.enumerated()), id: \.offset) { i, step in
                if i > 0 { Rectangle().fill(i <= reached ? Color.doorstock : Color.secondary.opacity(0.25)).frame(height: 2) }
                VStack(spacing: 4) {
                    Image(systemName: step.symbol)
                        .font(.body.weight(.semibold))
                        .frame(width: 40, height: 40)
                        .foregroundStyle(i <= reached ? Color.white : Color.secondary)
                        .background(i <= reached ? Color.doorstock : Color.secondary.opacity(0.12), in: Circle())
                    Text(step.rawValue).font(.caption2).foregroundStyle(i == reached ? Color.primary : Color.secondary)
                }
                .fixedSize()
            }
        }
        .padding(.vertical, 8)
    }
}

struct ScheduleField: View {
    @Binding var date: Date?

    var body: some View {
        Toggle("Scheduled", isOn: Binding(get: { date != nil }, set: { date = $0 ? (date ?? Date()) : nil }))
        if let d = date {
            DatePicker("Date", selection: Binding(get: { d }, set: { date = $0 }))
        }
    }
}

struct JobPartsEditor: View {
    @Environment(Store.self) private var store
    @Binding var job: Job

    var body: some View {
        ForEach($job.parts) { $p in
            Stepper("\(p.quantity) × \(store.part(p.partID)?.name ?? "Removed part")", value: $p.quantity, in: 1...99)
                .disabled(job.stockDeducted)
        }
        .onDelete { job.parts.remove(atOffsets: $0) }
        if !job.stockDeducted {
            Menu("Add a part") {
                ForEach(store.parts.filter { p in !job.parts.contains { $0.partID == p.id } }) { part in
                    Button(part.name) { job.parts.append(JobPart(partID: part.id, quantity: 1)) }
                }
            }
        }
    }
}

