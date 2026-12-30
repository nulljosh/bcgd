import SwiftUI

/// The tech's day: today's jobs in order with a route to each, and the parts to load.
struct TodayView: View {
    @Environment(Store.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    Shelf("My jobs", symbol: "calendar") {
                        if store.todayRoute.isEmpty {
                            EmptyTile(symbol: "sun.max", text: "Nothing scheduled today")
                        } else {
                            LazyVGrid(columns: Grid.cards, spacing: 12) {
                                ForEach(store.todayRoute) { job in
                                    NavigationLink(value: job.id) { JobCard(job: job, showsRoute: true) }.buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    if !store.todayNeeds.isEmpty {
                        Shelf("My parts", symbol: "shippingbox") {
                            VStack(spacing: 0) {
                                ForEach(store.todayNeeds) { n in
                                    HStack {
                                        Text(n.part.name).lineLimit(1)
                                        Spacer()
                                        Text("need \(n.needed), have \(n.part.quantity)")
                                            .font(.footnote)
                                            .foregroundStyle(n.short ? Color.red : Color.secondary)
                                    }
                                    .padding(.vertical, 12)
                                    if n.id != store.todayNeeds.last?.id { Divider() }
                                }
                            }
                            .padding(.horizontal, 16)
                            .background(Color.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .background(Color.page)
            .navigationTitle("Today")
            .navigationDestination(for: UUID.self) { JobDetailView(jobID: $0) }
        }
        #if os(iOS)
        .onChange(of: watchRows, initial: true) { _, rows in
            let jobs = store.todayRoute.count
            WatchLink.shared.send(summary: jobs == 0 ? "Nothing scheduled today" : jobs == 1 ? "1 job today" : "\(jobs) jobs today", rows: rows)
        }
        #endif
    }

    #if os(iOS)
    /// The watch gets the route in order, then what to load.
    private var watchRows: [[String: String]] {
        store.todayRoute.map { ["title": $0.customer, "detail": [$0.scheduled?.formatted(date: .omitted, time: .shortened), $0.address].compactMap { $0 }.joined(separator: " · "), "body": [$0.address, $0.detail].filter { !$0.isEmpty }.joined(separator: "\n\n")] }
            + store.todayNeeds.map { ["title": $0.part.name, "detail": "need \($0.needed), have \($0.part.quantity)"] }
    }
    #endif
}
