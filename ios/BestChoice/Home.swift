import SwiftUI

/// The homepage, section for section: hero, services, how a call works, why us, job photos,
/// reviews, towns.
struct HomeView: View {
    private let home = Site.home
    private let two = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                VStack(spacing: 40) {
                    lead
                    services
                    process
                    why
                    jobs
                    reviews
                    areas
                    footer
                }
                .padding(.top, 24)
                .padding(.bottom, 32)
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
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.sage)
                            Text(line).font(.copy(16)).foregroundStyle(.white)
                        }
                    }
                }
                CallAndBook(onDark: true).padding(.top, 8)
            }
        }
    }

    private var lead: some View {
        VStack(alignment: .leading, spacing: 12) {
            Heading(home.lead.title, size: 28)
            Text(home.lead.text).font(.copy()).foregroundStyle(Color.charcoal)
            SitePhoto(path: "Liftmaster-1.webp").scaledToFit().frame(height: 34).accessibilityLabel("LiftMaster")
        }
        .siteCard()
        .padding(.horizontal, 20)
    }

    private var services: some View {
        VStack(spacing: 16) {
            Heading(home.servicesTitle, centered: true)
            LazyVGrid(columns: two, spacing: 12) {
                ForEach(home.cards) { card in
                    NavigationLink(value: Route.service(card.slug)) {
                        VStack(alignment: .leading, spacing: 8) {
                            RoundIcon(symbol: Site.service(card.slug)?.symbol ?? "door.garage.closed")
                            Text(card.title).font(.subhead(20)).foregroundStyle(Color.deep)
                            Text(card.text).font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .frame(maxHeight: .infinity, alignment: .top)
                        .siteCard()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    private var process: some View {
        VStack(alignment: .leading, spacing: 16) {
            Heading("How a Service Call Works", color: .white)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(home.steps.enumerated()), id: \.element.id) { i, step in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i + 1)")
                            .font(.head(20))
                            .foregroundStyle(Color.deep)
                            .frame(width: 34, height: 34)
                            .background(.white, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.title).font(.subhead(21)).foregroundStyle(.white)
                            Text(step.text).font(.copy(15, relativeTo: .subheadline)).foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.deep)
    }

    private var why: some View {
        VStack(spacing: 16) {
            Heading("Why Langley Homeowners Choose Us", centered: true)
            VStack(spacing: 10) {
                ForEach(home.why) { point in
                    HStack(spacing: 12) {
                        RoundIcon(symbol: symbol(point.title), size: 40, square: true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(point.title).font(.subhead(20)).foregroundStyle(Color.deep)
                            Text(point.text).font(.copy(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                        }
                        Spacer(minLength: 0)
                    }
                    .siteCard()
                    .accessibilityElement(children: .combine)
                }
            }
            CallAndBook()
        }
        .padding(.horizontal, 20)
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
            Heading("On the Job", centered: true).padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(home.jobs) { job in
                        VStack(alignment: .leading, spacing: 8) {
                            SitePhoto(path: job.image)
                                .scaledToFill()
                                .frame(width: 260, height: 195)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .accessibilityLabel(job.alt)
                            Text(job.caption).font(.copyBold(14, relativeTo: .subheadline)).foregroundStyle(Color.charcoal)
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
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
        }
        .padding(.horizontal, 20)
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
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Logo(height: 44)
            Text("\(Shop.phoneText) · Langley, BC").font(.copy(13, relativeTo: .footnote)).foregroundStyle(Color.charcoal)
            Text("Open 24/7").font(.copy(13, relativeTo: .footnote)).foregroundStyle(Color.charcoal)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
    }
}
