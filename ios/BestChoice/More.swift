import SwiftUI

/// Contact: how to reach the shop, what you already asked for, towns, questions and the rest of the site.
struct MoreView: View {
    @EnvironmentObject private var router: Router
    @State private var requests: [Request] = []

    var body: some View {
        ScrollViewReader { proxy in page.qaScroll(proxy) }
    }

    private var page: some View {
        ScrollView {
            VStack(spacing: 0) {
                PlanksBand {
                    VStack(alignment: .leading, spacing: 12) {
                        Heading("Contact Us", size: 36, color: .white)
                        Text("Family-owned in Langley. Open 24/7.").font(.copyBold(17)).foregroundStyle(.white)
                    }
                }
                VStack(alignment: .leading, spacing: 32) {
                    contact
                    if !requests.isEmpty { sent }
                    towns.id("towns")
                    Questions().id("questions")
                    links.id("links")
                    Text("© \(Calendar.current.component(.year, from: Date()).formatted(.number.grouping(.never))) \(Shop.name)")
                        .font(.copy(13, relativeTo: .footnote)).foregroundStyle(Color.charcoal)
                        .frame(maxWidth: .infinity)
                }
                .padding(16)
            }
        }
        .background(Color.white)
        .navigationTitle("Contact")
        .onAppear { requests = Request.all() }
    }

    private var contact: some View {
        VStack(spacing: 12) {
            Link(destination: Shop.tel) { MoreRow(title: Shop.phoneText, symbol: "phone.fill", detail: "Phone, any time") }.buttonStyle(.plain)
            Link(destination: Shop.mailto) { MoreRow(title: Shop.email, symbol: "envelope.fill", detail: "Email") }.buttonStyle(.plain)
            Link(destination: Shop.maps) { MoreRow(title: "Langley, BC", symbol: "mappin.and.ellipse", detail: "Open in Maps") }.buttonStyle(.plain)
            Button { router.book() } label: { Label("Book a service", systemImage: "calendar") }
                .buttonStyle(Capsule50(fill: .teal))
                .padding(.top, 8)
        }
    }

    private var sent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Heading("Your Requests", size: 26)
            ForEach(requests.prefix(5)) { r in
                VStack(alignment: .leading, spacing: 4) {
                    Text(r.service).font(.copyBold()).foregroundStyle(Color.deep)
                    Text("Sent \(r.date.formatted(date: .long, time: .shortened))").font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                    if !r.message.isEmpty { Text(r.message).font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal).lineLimit(3) }
                }
                .siteCard()
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var towns: some View {
        VStack(alignment: .leading, spacing: 12) {
            Heading("Areas We Serve", size: 26)
            Flow {
                ForEach(Site.home.areas) { town in
                    NavigationLink(value: Route.area(town.slug)) { Pill(text: town.name) }.buttonStyle(.plain)
                }
            }
        }
    }

    private var links: some View {
        VStack(alignment: .leading, spacing: 12) {
            Heading("More", size: 26)
            NavigationLink(value: Route.reviews) { MoreRow(title: "Reviews", symbol: "star.fill") }.buttonStyle(.plain)
            ForEach([("About us", "/about-us/", "person.3.fill"), ("Specials", "/specials/", "tag.fill")], id: \.1) { title, path, symbol in
                if Site.pages[path] != nil {
                    NavigationLink(value: Route.page(path)) { MoreRow(title: title, symbol: symbol) }.buttonStyle(.plain)
                }
            }
            Link(destination: Shop.site.appendingPathComponent("privacy")) { MoreRow(title: "Privacy", symbol: "lock.fill") }.buttonStyle(.plain)
            Link(destination: Shop.site) { MoreRow(title: "Visit the website", symbol: "safari.fill") }.buttonStyle(.plain)
            ForEach(Shop.social, id: \.url) { account in
                Link(destination: account.url) { MoreRow(title: account.name, symbol: "arrow.up.right.square.fill") }.buttonStyle(.plain)
            }
        }
    }
}

struct ReviewsView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PlanksBand {
                    VStack(alignment: .leading, spacing: 12) {
                        Heading("Trusted Across the Lower Mainland", size: 36, color: .white)
                        Text("What customers say about the work.").font(.copyBold(17)).foregroundStyle(.white)
                    }
                }
                LazyVStack(spacing: 12) {
                    ForEach(Site.reviews) { review in
                        VStack(alignment: .leading, spacing: 8) {
                            Stars()
                            Text(review.text).font(.copy()).foregroundStyle(Color.charcoal)
                            Text(review.name).font(.copyBold(14, relativeTo: .subheadline)).foregroundStyle(Color.deep)
                        }
                        .siteCard()
                        .accessibilityElement(children: .combine)
                    }
                    Link(destination: Shop.google) { MoreRow(title: "See us on Google", symbol: "globe") }.buttonStyle(.plain).padding(.top, 8)
                    Link(destination: Shop.yelp) { MoreRow(title: "See us on Yelp", symbol: "globe") }.buttonStyle(.plain)
                    CallAndBook().padding(.top, 8)
                }
                .padding(16)
            }
        }
        .background(Color.white)
        .navigationTitle("Reviews")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// His questions and answers, one open at a time: on the homepage and on Contact, as on the site.
struct Questions: View {
    @State private var open: String?
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Heading("Questions", size: 26)
            ForEach(Site.home.faq) { item in
                let shown = open == item.q
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        withAnimation(still ? nil : .easeInOut(duration: 0.2)) { open = shown ? nil : item.q }
                    } label: {
                        HStack(spacing: 12) {
                            Text(item.q).font(.copyBold()).foregroundStyle(Color.deep).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.down").font(.footnote.weight(.semibold)).foregroundStyle(Color.teal)
                                .rotationEffect(.degrees(shown ? 180 : 0))
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(shown ? "Hides the answer" : "Shows the answer")
                    if shown {
                        Text(item.a).font(.copy()).foregroundStyle(Color.charcoal).padding(.top, 4).padding(.bottom, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(Color.surface)
                .overlay(alignment: .bottom) { Rectangle().fill(Color.deep).frame(height: 3) }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
}
