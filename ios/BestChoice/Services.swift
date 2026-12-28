import SwiftUI

/// Every service, searchable by what the door is doing ("grinding", "crooked", "won't close").
struct ServicesView: View {
    @State private var search = ""

    private struct Hit: Identifiable {
        let service: Service
        let sign: String?
        var id: String { service.slug }
    }

    private var hits: [Hit] {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return Site.services.map { Hit(service: $0, sign: nil) } }
        return Site.services.compactMap { s in
            if let sign = s.signs.first(where: { $0.localizedCaseInsensitiveContains(q) }) { return Hit(service: s, sign: sign) }
            return s.name.localizedCaseInsensitiveContains(q) || s.lead.localizedCaseInsensitiveContains(q) ? Hit(service: s, sign: nil) : nil
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(hits) { hit in
                    NavigationLink(value: Route.service(hit.service.slug)) {
                        HStack(spacing: 12) {
                            RoundIcon(symbol: hit.service.symbol)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(hit.service.name).font(.subhead(21)).foregroundStyle(Color.deep).multilineTextAlignment(.leading)
                                Text(hit.sign ?? hit.service.lead)
                                    .font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.teal).accessibilityHidden(true)
                        }
                        .siteCard()
                    }
                    .buttonStyle(.plain)
                }
                if hits.isEmpty {
                    VStack(spacing: 12) {
                        Text("Nothing matches that. Tell us what the door is doing and we will sort it out.")
                            .font(.copy()).foregroundStyle(Color.charcoal).multilineTextAlignment(.center)
                        CallAndBook()
                    }
                    .padding(.top, 24)
                }
            }
            .padding(16)
        }
        .background(Color.white)
        .navigationTitle("Services")
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "What is the door doing?")
    }
}

struct ServiceView: View {
    let slug: String

    var body: some View {
        if let service = Site.service(slug) {
            ScrollView {
                VStack(spacing: 0) {
                    PlanksBand {
                        VStack(alignment: .leading, spacing: 12) {
                            Heading(service.name, size: 36, color: .white)
                            Text(service.lead).font(.copyBold(17)).foregroundStyle(.white)
                        }
                    }
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            Heading("Signs you need this", size: 26)
                            ForEach(service.signs, id: \.self) { sign in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.teal).accessibilityHidden(true)
                                    Text(sign).font(.copy()).foregroundStyle(Color.charcoal)
                                }
                            }
                        }
                        .siteCard()
                        if let detail = service.detail, !detail.isEmpty {
                            Text(detail).font(.copy(17)).foregroundStyle(Color.charcoal)
                        }
                        CallAndBook(service: Site.option(for: service))
                        if Site.pages["/\(slug)/"] != nil {
                            NavigationLink(value: Route.page("/\(slug)/")) { MoreRow(title: "Read more about \(service.name.lowercased())", symbol: "doc.text.fill") }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                }
            }
            .background(Color.white)
            .navigationTitle(Site.shortName(service))
            .navigationBarTitleDisplayMode(.inline)
        } else {
            PageView(path: "/\(slug)/")
        }
    }
}

struct AreaView: View {
    let slug: String

    var body: some View {
        let area = Site.area(slug)
        let name = area?.name ?? Site.home.areas.first { $0.slug == slug }?.name ?? "Lower Mainland"
        ScrollView {
            VStack(spacing: 0) {
                PlanksBand {
                    VStack(alignment: .leading, spacing: 12) {
                        Heading("Garage Door Repair in \(name)", size: 36, color: .white)
                        if let blurb = area?.blurb { Text(blurb).font(.copyBold(17)).foregroundStyle(.white) }
                    }
                }
                VStack(alignment: .leading, spacing: 24) {
                    CallAndBook()
                    if Site.pages["/service-areas/\(slug)/"] != nil {
                        NavigationLink(value: Route.page("/service-areas/\(slug)/")) { MoreRow(title: "About our work in \(name)", symbol: "mappin.and.ellipse") }
                            .buttonStyle(.plain)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Heading("What we fix", size: 26)
                        ForEach(Site.home.cards) { card in
                            NavigationLink(value: Route.service(card.slug)) { MoreRow(title: card.title, symbol: Site.service(card.slug)?.symbol ?? "door.garage.closed") }
                                .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(Color.white)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A plain row that goes somewhere.
struct MoreRow: View {
    let title: String
    let symbol: String
    var detail: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.body.weight(.semibold)).foregroundStyle(Color.teal).frame(width: 28).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.copyBold()).foregroundStyle(Color.deep).multilineTextAlignment(.leading)
                if let detail { Text(detail).font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal).multilineTextAlignment(.leading) }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.teal).accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
