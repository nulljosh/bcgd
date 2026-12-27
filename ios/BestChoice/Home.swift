import SwiftUI

/// The homepage, section for section and in the site's colours: hero and video, the sage card,
/// three generations, services, how a call works, why us, job photos, reviews, towns, footer.
struct HomeView: View {
    @EnvironmentObject private var router: Router
    @Environment(\.dynamicTypeSize) private var typeSize
    private let home = Site.home

    /// Two across, one when the text is very large.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollViewReader { proxy in page.qaScroll(proxy) }
    }

    private var page: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                lead.id("lead")
                three.id("three")
                services.id("services")
                process.id("process")
                why.id("why")
                jobs.id("jobs")
                reviews.id("reviews")
                areas.id("areas")
                footer.id("footer")
            }
        }
        .background(Color.white)
        .toolbar { ToolbarItem(placement: .principal) { Logo() } }
    }

    private var hero: some View {
        PlanksBand {
            VStack(alignment: .leading, spacing: 16) {
                Heading(home.hero.title, size: 40, color: .white)
                Text(home.hero.sub).font(.copyBold(17)).foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(home.hero.bullets, id: \.self) { line in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.sage).accessibilityHidden(true)
                            Text(line).font(.copy(16)).foregroundStyle(.white)
                        }
                    }
                }
                CallAndBook(onDark: true).padding(.top, 8)
                video.padding(.top, 16)
            }
        }
    }

    private var video: some View {
        VStack(spacing: 12) {
            Text(home.video.caption).font(.subhead(21)).foregroundStyle(.white).multilineTextAlignment(.center)
            if let url = URL(string: "https://www.youtube.com/watch?v=\(home.video.id)") {
                Link(destination: url) {
                    Color.black
                        .aspectRatio(16 / 9, contentMode: .fit)
                        .overlay { SitePhoto(path: home.video.image).scaledToFill() }
                        .overlay {
                            Image(systemName: "play.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 60, height: 60)
                                .background(Color.teal, in: Circle())
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play video: \(Shop.name)")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color.teal.opacity(0.7), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.white, lineWidth: 2))
    }

    private var lead: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Heading(home.lead.title, size: 30)
                Text(home.lead.text).font(.copyBold()).foregroundStyle(Color.ink)
                SitePhoto(path: "Liftmaster-1.webp").scaledToFit().frame(height: 34).accessibilityLabel("LiftMaster")
                CallAndBook(onDark: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.sage)
            SitePhoto(path: home.leadImage)
                .scaledToFit()
                .accessibilityLabel("Best Choice Garage Doors service van")
        }
        .padding(12)
        .background(Color.teal)
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 24)
    }

    private var three: some View {
        VStack(spacing: 16) {
            Heading(home.three.title, size: 32, color: .white, centered: true)
            Text(home.three.text).font(.copy(17)).foregroundStyle(.white).multilineTextAlignment(.center)
            Button { router.book() } label: { Label("Book a service", systemImage: "calendar") }
                .buttonStyle(Capsule50(fill: .charcoal, outline: .white))
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 56)
        .frame(maxWidth: .infinity)
        .background(Color.deep)
        .clipShape(Slanted())
    }

    private var services: some View {
        VStack(spacing: 16) {
            Heading(home.servicesTitle, centered: true)
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(home.cards) { card in
                    NavigationLink(value: Route.service(card.slug)) {
                        VStack(spacing: 8) {
                            RoundIcon(symbol: Site.service(card.slug)?.symbol ?? "door.garage.closed", size: 56)
                            Text(card.title).font(.head(21)).underline().foregroundStyle(Color.teal)
                            Text(card.text).font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                            Spacer(minLength: 0)
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .siteCard(fill: .white)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 32)
        .background(Color.surface)
    }

    private var process: some View {
        VStack(spacing: 16) {
            Heading("How a Service Call Works", centered: true)
            CallAndBook()
            VStack(alignment: .leading, spacing: 16) {
                ForEach(home.steps) { step in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: "checkmark")
                            .font(.body.weight(.bold))
                            .foregroundStyle(Color.teal)
                            .frame(width: 36, height: 36)
                            .background(.white, in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.title).font(.subhead(23)).foregroundStyle(.white)
                            Text(step.text).font(.copy(15, relativeTo: .subheadline)).foregroundStyle(.white)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(20)
            .background {
                ZStack {
                    Color.planks
                    SitePhoto(path: "Accents-Walnut-Planks.webp").scaledToFill()
                    Color.black.opacity(0.55)
                }
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.teal, lineWidth: 2))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 32)
    }

    private var why: some View {
        VStack(spacing: 14) {
            Heading("Why Langley Homeowners Choose Us", color: .white, centered: true)
            ForEach(home.why) { point in
                VStack(spacing: 8) {
                    RoundIcon(symbol: symbol(point.title), size: 52, square: true)
                    Text(point.title).font(.subhead(23)).foregroundStyle(.white)
                    Text(point.text).font(.copy(15, relativeTo: .subheadline)).foregroundStyle(.white)
                }
                .multilineTextAlignment(.center)
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(Color.deep.opacity(0.9), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .accessibilityElement(children: .combine)
            }
            CallAndBook(onDark: true)
        }
        .padding(20)
        .background {
            ZStack {
                Color.deep
                SitePhoto(path: "langley-subd.webp").scaledToFill()
                Color.teal.opacity(0.55)
            }
            .accessibilityHidden(true)
            // The photo fills past the edges and must not swallow taps above and below.
            .allowsHitTesting(false)
        }
        .clipped()
    }

    private func symbol(_ title: String) -> String {
        switch title {
        case "Three Generations": "person.3.fill"
        case "Repair First": "wrench.adjustable.fill"
        case "In-House Team": "house.fill"
        case "Straight Talk": "bubble.left.fill"
        case "Fast Response": "bolt.fill"
        default: "checkmark"
        }
    }

    private var jobs: some View {
        VStack(spacing: 16) {
            Heading("On the Job", centered: true)
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(home.jobs) { job in
                    VStack(spacing: 6) {
                        Color.surface
                            .aspectRatio(4 / 3, contentMode: .fit)
                            .overlay { SitePhoto(path: job.image).scaledToFill() }
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        Text(job.caption).font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                            .multilineTextAlignment(.center)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(job.alt)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 32)
    }

    private var reviews: some View {
        VStack(spacing: 16) {
            Heading("Trusted Across the Lower Mainland", centered: true)
            ForEach(home.quotes) { quote in
                VStack(alignment: .leading, spacing: 8) {
                    Stars()
                    Text("\u{201C}\(quote.text)\u{201D}").font(.copy()).foregroundStyle(Color.charcoal)
                    Text(quote.name).font(.copyBold(14, relativeTo: .subheadline)).foregroundStyle(Color.deep)
                }
                .siteCard()
                .accessibilityElement(children: .combine)
            }
            NavigationLink(value: Route.reviews) {
                Text("Read all the reviews").font(.copyBold()).underline().foregroundStyle(Color.teal).frame(minHeight: 44)
            }
            HStack(spacing: 24) {
                badge("google-logo.webp", "Google reviews", Shop.google)
                badge("yelp.webp", "Yelp", Shop.yelp)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 40)
    }

    private func badge(_ image: String, _ label: String, _ url: URL) -> some View {
        Link(destination: url) { SitePhoto(path: image).scaledToFit().frame(width: 72, height: 72) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }

    private var areas: some View {
        VStack(spacing: 16) {
            Heading("Areas We Serve", centered: true)
            Flow {
                ForEach(home.areas) { town in
                    NavigationLink(value: Route.area(town.slug)) { Pill(text: town.name) }.buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 40)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            Logo(height: 52)
            Link(destination: Shop.tel) { Text(Shop.phoneText).font(.copyBold()).foregroundStyle(.white).frame(minHeight: 44) }
                .buttonStyle(.plain)
            Link(destination: Shop.mailto) { Text(Shop.email).font(.copy(15, relativeTo: .subheadline)).foregroundStyle(.white).frame(minHeight: 44) }
                .buttonStyle(.plain)
            Text("Langley, BC · Open 24/7").font(.copy(14, relativeTo: .subheadline)).foregroundStyle(.white)
            Flow {
                ForEach(Shop.social, id: \.url) { account in
                    Link(destination: account.url) {
                        Text(account.name)
                            .font(.copyBold(13, relativeTo: .footnote))
                            .foregroundStyle(Color.deep)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Text("© \(Calendar.current.component(.year, from: Date()).formatted(.number.grouping(.never))) \(Shop.name)")
                .font(.copy(12, relativeTo: .caption)).foregroundStyle(.white)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 40)
        .frame(maxWidth: .infinity)
        .background(Color.deep)
    }
}

/// The site's band with both edges cut on the slant.
struct Slanted: Shape {
    var drop: CGFloat = 28
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + drop))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - drop))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
