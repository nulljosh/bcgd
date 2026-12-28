import Foundation
import SwiftUI

extension Color {
    // Doorstock blue, from brand/tokens.css (--accent). The website keeps the shop's teal.
    // Dark mode lifts it to --accent-light (#3a86ff) so it stays readable on black.
    #if os(macOS)
    static let doorstock = Color(nsColor: NSColor(name: nil) {
        $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(red: 0x3A / 255, green: 0x86 / 255, blue: 0xFF / 255, alpha: 1)
            : NSColor(red: 0x1B / 255, green: 0x4F / 255, blue: 0xC4 / 255, alpha: 1)
    })
    #else
    static let doorstock = Color(uiColor: UIColor {
        $0.userInterfaceStyle == .dark
            ? UIColor(red: 0x3A / 255, green: 0x86 / 255, blue: 0xFF / 255, alpha: 1)
            : UIColor(red: 0x1B / 255, green: 0x4F / 255, blue: 0xC4 / 255, alpha: 1)
    })
    #endif
}

struct Part: Identifiable, Codable {
    var id = UUID()
    var name: String
    var category: String
    var quantity: Int
    var lowStockThreshold: Int = 2
    // Everything below is optional: a non-optional key would fail to decode older saves and synced rows,
    // and a part that fails to decode on pull is dropped from the shelf.
    var costCents: Int? = nil
    var wire: Double? = nil            // torsion spring specs, inches
    var insideDiameter: Double? = nil
    var length: Double? = nil
    var wind: Wind? = nil

    var isLowStock: Bool { quantity <= lowStockThreshold }
    var isSpring: Bool { category.localizedCaseInsensitiveContains("spring") }

    /// `.225 × 2" ID × 24" LH`, or nil when no spring specs are set.
    var specs: String? {
        let bits = [wire.map(Part.wireText), insideDiameter.map { Part.inches($0) + " ID" }, length.map(Part.inches), wind?.rawValue].compactMap { $0 }
        return bits.isEmpty ? nil : bits.joined(separator: " × ")
    }

    static func wireText(_ w: Double) -> String {
        let s = String(format: "%.3f", w)
        return s.hasPrefix("0") ? String(s.dropFirst()) : s
    }
    static func inches(_ v: Double) -> String { String(format: "%g", v) + "\"" }
}

enum Wind: String, Codable, CaseIterable {
    case left = "LH", right = "RH"
}

/// Cents as `12.50`, never localized, so a CSV stays a CSV on a French-Canadian phone.
func money(_ cents: Int) -> String { String(format: "%d.%02d", cents / 100, cents % 100) }

/// What someone typed in a number field: "$12.50", "12,99", ".225". Empty or junk is nil.
func decimal(_ typed: String) -> Double? {
    let s = typed.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "$\""))).replacingOccurrences(of: ",", with: ".")
    return Double(s).flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
}

enum JobStatus: String, Codable, CaseIterable {
    case lead = "Lead"
    case quote = "Quote"
    case scheduled = "Scheduled"
    case complete = "Complete"
    case paid = "Paid"

    var next: JobStatus? {
        let all = JobStatus.allCases
        guard let i = all.firstIndex(of: self), i + 1 < all.count else { return nil }
        return all[i + 1]
    }
}

struct JobPart: Identifiable, Codable, Hashable {
    var id: UUID { partID }
    var partID: UUID
    var quantity: Int
    var unitCostCents: Int? = nil   // the part's cost when the job was completed
}

extension Job {
    /// A row from the website's bcgd_leads table, or nil without a name and phone.
    init?(lead row: [String: Any]) {
        guard let name = row["name"] as? String, !name.isEmpty, let phone = row["phone"] as? String, !phone.isEmpty else { return nil }
        self.init(customer: name)
        if let id = (row["id"] as? String).flatMap(UUID.init(uuidString:)) { self.id = id }
        let stamps = ISO8601DateFormatter()
        stamps.formatOptions = [.withInternetDateTime, .withFractionalSeconds]   // what the API writes
        if let stamp = row["created_at"] as? String, let date = stamps.date(from: stamp) { created = date }
        detail = [phone, row["service"] as? String, row["message"] as? String]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n")
        status = .lead
    }
}

extension Job {
    /// A North American number anywhere in the notes. Dates, model numbers and postal codes are not.
    private static let phonePattern = try! NSRegularExpression(
        pattern: #"(?<![0-9])(?:\+?1[ .-]?)?\(?[2-9][0-9]{2}\)?[ .-]?[0-9]{3}[ .-]?[0-9]{4}(?![0-9])"#)
    /// The choices on the booking form, the same on the website and in the customer app.
    private static let bookable: Set<String> = ["Garage Door Repair", "Maintenance", "Emergency Repair", "Springs", "Cables",
                                                "Rollers", "Hinges", "Track", "Panels", "Keypads", "Clickers", "Weather Strips"]

    /// The customer's number, when the notes carry one. Website and app bookings put it on the first line.
    var phone: String? {
        let all = NSRange(detail.startIndex..., in: detail)
        guard let found = Job.phonePattern.firstMatch(in: detail, range: all), let range = Range(found.range, in: detail) else { return nil }
        return String(detail[range])
    }

    var callURL: URL? { phone.flatMap { URL(string: "tel:" + $0.filter { $0.isNumber || $0 == "+" }) } }

    /// What a booking asked for: the choice written under the phone number, e.g. "Springs".
    var service: String? {
        let lines = detail.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
        guard status == .lead, lines.count > 1, let phone, lines[0].contains(phone), Job.bookable.contains(lines[1]) else { return nil }
        return lines[1]
    }
}

struct Job: Identifiable, Codable {
    var id = UUID()
    var customer: String
    var address: String = ""
    var detail: String = ""
    var status: JobStatus = .lead
    var created = Date()
    var scheduled: Date? = nil
    var assignee: String? = nil   // shop member id; nil = anyone
    var parts: [JobPart] = []
    var stockDeducted = false
    var completed: Date? = nil

    init(customer: String) { self.customer = customer }

    // 1.0 saves have none of the newer keys. Synthesized decoding would throw on them,
    // the store would fall back to the seed list and overwrite the shop's real stock.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        customer = try c.decode(String.self, forKey: .customer)
        address = try c.decodeIfPresent(String.self, forKey: .address) ?? ""
        detail = try c.decodeIfPresent(String.self, forKey: .detail) ?? ""
        status = try c.decodeIfPresent(JobStatus.self, forKey: .status) ?? .lead
        created = try c.decodeIfPresent(Date.self, forKey: .created) ?? Date()
        scheduled = try c.decodeIfPresent(Date.self, forKey: .scheduled)
        assignee = try c.decodeIfPresent(String.self, forKey: .assignee)
        parts = try c.decodeIfPresent([JobPart].self, forKey: .parts) ?? []
        stockDeducted = try c.decodeIfPresent(Bool.self, forKey: .stockDeducted) ?? false
        completed = try c.decodeIfPresent(Date.self, forKey: .completed)
    }

    var isToday: Bool { scheduled.map(Calendar.current.isDateInToday) ?? false }
}

struct PartNeed: Identifiable {
    let part: Part
    let needed: Int
    var id: UUID { part.id }
    var short: Bool { part.quantity < needed }
}

extension Job {
    /// Apple Maps directions to the address; opens Maps on both Mac and iPhone.
    var routeURL: URL? {
        let a = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !a.isEmpty else { return nil }
        var c = URLComponents(string: "https://maps.apple.com/")
        c?.queryItems = [URLQueryItem(name: "daddr", value: a)]
        return c?.url
    }
}

struct StockChange: Identifiable, Codable {
    var id = UUID()
    var date = Date()
    var partName: String
    var delta: Int
    var reason: String
}

struct Saved: Codable {
    var parts: [Part]
    var jobs: [Job]
    var history: [StockChange] = []

    init(parts: [Part], jobs: [Job], history: [StockChange]) {
        self.parts = parts; self.jobs = jobs; self.history = history
    }

    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        parts = try c.decode([Part].self, forKey: .parts)
        jobs = try c.decodeIfPresent([Job].self, forKey: .jobs) ?? []
        history = try c.decodeIfPresent([StockChange].self, forKey: .history) ?? []
    }

    static func decode(_ data: Data) -> Saved? { try? JSONDecoder().decode(Saved.self, from: data) }
}

@Observable
final class Store {
    var parts: [Part] { didSet { save() } }
    var jobs: [Job] { didSet { save() } }
    var history: [StockChange] { didSet { save() } }

    // Local copy in UserDefaults; Account syncs it with the shop when signed in.
    private static let key = "bcgd.store"
    /// Set by Account: this device's member id and each member's short name. Not saved.
    @ObservationIgnored var me: String?
    var crewNames: [String: String] = [:]
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored var onAdjust: ((UUID, Int) -> Void)?

    init() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: Self.key) {
            if let saved = Saved.decode(data) {
                parts = saved.parts; jobs = saved.jobs; history = saved.history
                return
            }
            // Never lose data we can't read: park it before seeding.
            defaults.set(data, forKey: Self.key + ".unreadable." + String(Int(Date().timeIntervalSince1970)))
        }
        parts = Store.seedParts; jobs = []; history = []
    }

    private func save() {
        if let data = try? JSONEncoder().encode(Saved(parts: parts, jobs: jobs, history: history)) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
        onChange?()
    }

    func replace(parts: [Part], jobs: [Job]) {
        self.parts = parts
        self.jobs = jobs
    }

    var lowStockParts: [Part] { parts.filter(\.isLowStock) }
    var todayJobs: [Job] { jobs.filter { $0.isToday && $0.status == .scheduled } }

    func part(_ id: UUID) -> Part? { parts.first { $0.id == id } }

    /// Bookings nobody has quoted yet, newest first.
    var newLeads: [Job] { jobs.filter { $0.status == .lead }.sorted { $0.created > $1.created } }

    /// Scheduled jobs from now through the next seven days, in time order.
    var weekAhead: [Job] {
        let start = Calendar.current.startOfDay(for: Date())
        guard let end = Calendar.current.date(byAdding: .day, value: 7, to: start) else { return [] }
        return jobs.filter { j in j.status == .scheduled && (j.scheduled.map { $0 >= start && $0 < end } ?? false) }
            .sorted { ($0.scheduled ?? .distantFuture) < ($1.scheduled ?? .distantFuture) }
    }

    /// What the shelf is worth at cost, or nil while no part has a cost.
    var stockValueCents: Int? {
        let priced = parts.filter { $0.costCents != nil }
        return priced.isEmpty ? nil : priced.reduce(0) { $0 + ($1.costCents ?? 0) * $1.quantity }
    }
    var unpricedParts: Int { parts.filter { $0.costCents == nil }.count }

    /// Today's route: jobs assigned to me first, then time order.
    var todayRoute: [Job] {
        todayJobs.sorted {
            let (a, b) = ($0.assignee == me && me != nil, $1.assignee == me && me != nil)
            if a != b { return a }
            return ($0.scheduled ?? .distantFuture) < ($1.scheduled ?? .distantFuture)
        }
    }

    /// What today's jobs need off the shelf, summed per part. Jobs already past stock deduction need nothing.
    var todayNeeds: [PartNeed] {
        var totals: [UUID: Int] = [:]
        for j in todayJobs where !j.stockDeducted { for p in j.parts { totals[p.partID, default: 0] += p.quantity } }
        return parts.compactMap { part in totals[part.id].map { PartNeed(part: part, needed: $0) } }
    }

    /// Every stock change goes through here so the history stays complete. Never below zero.
    func adjust(_ id: UUID, by delta: Int, reason: String) {
        guard let i = parts.firstIndex(where: { $0.id == id }) else { return }
        let new = max(0, parts[i].quantity + delta)
        let applied = new - parts[i].quantity
        guard applied != 0 else { return }
        parts[i].quantity = new
        onAdjust?(id, applied)
        history.insert(StockChange(partName: parts[i].name, delta: applied, reason: reason), at: 0)
    }

    /// Moving a job into Complete takes its parts off the shelf, once.
    func advance(_ jobID: UUID) {
        guard let i = jobs.firstIndex(where: { $0.id == jobID }), let next = jobs[i].status.next else { return }
        if next == .complete && !jobs[i].stockDeducted {
            var job = jobs[i]
            for k in job.parts.indices {
                job.parts[k].unitCostCents = part(job.parts[k].partID)?.costCents
                adjust(job.parts[k].partID, by: -job.parts[k].quantity, reason: "Job: \(job.customer)")
            }
            job.stockDeducted = true
            job.completed = Date()
            jobs[i] = job
        }
        jobs[i].status = next
    }

    func reorderURL(to email: String) -> URL? {
        let lines = lowStockParts.map { "\($0.name): \($0.quantity) left" }.joined(separator: "\n")
        var c = URLComponents(string: "mailto:\(email)")
        c?.queryItems = [URLQueryItem(name: "subject", value: "Reorder"), URLQueryItem(name: "body", value: lines)]
        return c?.url
    }

    var csv: String {
        let esc = { (s: String) in "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        return (["Name,Category,Quantity,Low stock at,Cost each"] + parts.map {
            "\(esc($0.name)),\(esc($0.category)),\($0.quantity),\($0.lowStockThreshold),\($0.costCents.map(money) ?? "")"
        }).joined(separator: "\n")
    }

    /// Parts used on jobs completed in `month`, one row per part per job, oldest first.
    /// Plain numbers, ISO dates and no totals row, so QuickBooks or a spreadsheet imports it as is.
    static func accountantCSV(jobs: [Job], parts: [Part], month: Date, calendar: Calendar = .current) -> String {
        let esc = { (s: String) in "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX"); day.calendar = calendar; day.timeZone = calendar.timeZone
        day.dateFormat = "yyyy-MM-dd"
        guard let range = calendar.dateInterval(of: .month, for: month) else { return "" }
        let done = jobs.compactMap { job -> (Date, Job)? in
            // Jobs completed before completion dates were kept fall back to their schedule.
            let when = job.completed ?? job.scheduled ?? job.created
            return job.stockDeducted && range.contains(when) ? (when, job) : nil
        }.sorted { $0.0 < $1.0 }
        var rows = ["Date,Job,Customer,Item,Category,Qty,Unit Cost,Amount"]
        for (when, job) in done {
            for jp in job.parts {
                let part = parts.first { $0.id == jp.partID }
                // ponytail: no cost saved on the job means the part's cost today; blank if it has none
                let cost = jp.unitCostCents ?? part?.costCents
                rows.append([day.string(from: when), String(job.id.uuidString.prefix(8)), esc(job.customer),
                             esc(part?.name ?? "Removed part"), esc(part?.category ?? ""), "\(jp.quantity)",
                             cost.map(money) ?? "", cost.map { money($0 * jp.quantity) } ?? ""].joined(separator: ","))
            }
        }
        return rows.joined(separator: "\n")
    }

    var backup: Data { (try? JSONEncoder().encode(Saved(parts: parts, jobs: jobs, history: history))) ?? Data() }

    func restore(_ data: Data) -> Bool {
        guard let saved = Saved.decode(data) else { return false }
        parts = saved.parts; jobs = saved.jobs; history = saved.history
        return true
    }

    // ponytail: writes the export on each call; it's a few KB, fine until inventories get big
    func exportFile(_ name: String, _ data: Data) -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? data.write(to: url)
        return url
    }

    static let seedParts: [Part] = [
        Part(name: "Torsion Spring .225 x 24\"", category: "Springs", quantity: 6),
        Part(name: "Torsion Spring .250 x 30\"", category: "Springs", quantity: 4),
        Part(name: "Extension Spring 120 lb", category: "Springs", quantity: 3),
        Part(name: "Cable 8' Door", category: "Cables", quantity: 10),
        Part(name: "Cable 7' Door", category: "Cables", quantity: 8),
        Part(name: "Roller 2\" Nylon", category: "Rollers", quantity: 20),
        Part(name: "Roller 3\" Steel", category: "Rollers", quantity: 12),
        Part(name: "Hinge #1", category: "Hardware", quantity: 15),
        Part(name: "Hinge #2", category: "Hardware", quantity: 15),
        Part(name: "Bottom Bracket Pair", category: "Hardware", quantity: 5),
        Part(name: "LiftMaster 87504-267", category: "Openers", quantity: 2),
        Part(name: "LiftMaster 84602", category: "Openers", quantity: 2),
        Part(name: "LiftMaster Remote 893MAX", category: "Openers", quantity: 8),
        Part(name: "Weather Seal 9'", category: "Seals", quantity: 6),
        Part(name: "Weather Seal 16'", category: "Seals", quantity: 4),
    ]
}
