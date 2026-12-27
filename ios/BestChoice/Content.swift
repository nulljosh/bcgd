import Foundation

// Everything the app says comes from the website's own files: data/*.json, and home.json,
// which ios/sync.js pulls out of index.html.

struct Service: Codable, Identifiable, Hashable {
    let slug: String
    let name: String
    let lead: String
    let signs: [String]
    let detail: String?
    var id: String { slug }

    var symbol: String {
        switch slug {
        case "garage-door-repair": "wrench.and.screwdriver.fill"
        case "garage-door-maintenance": "checklist"
        case "emergency-garage-door-repair": "light.beacon.max.fill"
        case "garage-door-springs", "garage-door-torsion-spring-repair": "arrow.up.and.down"
        case "garage-door-cable", "garage-door-cable-replacement": "cable.connector"
        case "garage-door-rollers", "garage-door-roller-replacement": "circle.circle.fill"
        case "garage-door-hinge": "link"
        case "garage-door-track-repair": "point.topleft.down.curvedto.point.bottomright.up"
        case "garage-door-panel-and-section-repair": "rectangle.split.1x2.fill"
        case "garage-door-keypads": "circle.grid.3x3.fill"
        case "garage-door-clickers": "dot.radiowaves.left.and.right"
        case "garage-door-bottom-weather-strips": "drop.fill"
        default: "door.garage.closed"
        }
    }
}

struct Area: Codable, Identifiable, Hashable {
    let slug: String
    let name: String
    let blurb: String
    var id: String { slug }
}

struct Review: Codable, Identifiable, Hashable {
    let name: String
    let text: String
    var id: String { name + text.prefix(24) }
}

/// One page or post of his own words, as imported from bcgaragedoors.ca.
struct Page: Codable, Identifiable, Hashable {
    let path: String
    let kind: String
    let h1: String
    let date: String?
    let body: String
    let image: String?
    let alt: String?
    let description: String?
    var id: String { path }

    static func == (a: Page, b: Page) -> Bool { a.path == b.path }
    func hash(into h: inout Hasher) { h.combine(path) }

    var day: String? {
        guard let date else { return nil }
        let parse = DateFormatter()
        parse.locale = Locale(identifier: "en_US_POSIX"); parse.dateFormat = "yyyy-MM-dd"; parse.timeZone = TimeZone(identifier: "UTC")
        guard let d = parse.date(from: date) else { return nil }
        let show = DateFormatter()
        show.locale = Locale(identifier: "en_CA"); show.dateStyle = .long; show.timeZone = TimeZone(identifier: "UTC")
        return show.string(from: d)
    }
}

struct Home: Codable {
    struct Hero: Codable { let title: String; let sub: String; let bullets: [String] }
    struct Lead: Codable { let title: String; let text: String }
    struct Video: Codable { let caption: String; let id: String; let image: String }
    struct Card: Codable, Identifiable { let slug: String; let title: String; let text: String; var id: String { slug } }
    struct Point: Codable, Identifiable { let title: String; let text: String; var id: String { title } }
    struct Job: Codable, Identifiable { let image: String; let alt: String; let caption: String; var id: String { image } }
    struct Quote: Codable, Identifiable { let text: String; let name: String; var id: String { name } }
    struct Town: Codable, Identifiable { let slug: String; let name: String; var id: String { slug } }
    struct QA: Codable, Identifiable { let q: String; let a: String; var id: String { q } }

    let phone: String
    let email: String
    let hero: Hero
    let lead: Lead
    let leadImage: String
    let three: Lead
    let video: Video
    let social: [String]
    let servicesTitle: String
    let cards: [Card]
    let steps: [Point]
    let why: [Point]
    let jobs: [Job]
    let quotes: [Quote]
    let areas: [Town]
    let options: [String]
    let faq: [QA]
}

enum Site {
    static let home: Home = load("home")
    static let services: [Service] = load("services")
    static let areas: [Area] = load("areas")
    static let reviews: [Review] = load("reviews")
    static let pages: [String: Page] = Dictionary((load("wp") as [Page]).map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
    static let posts: [Page] = pages.values.filter { $0.kind == "post" }.sorted { ($0.date ?? "", $0.path) > ($1.date ?? "", $1.path) }

    static func service(_ slug: String) -> Service? { services.first { $0.slug == slug } }
    /// The short name the homepage card uses, for titles with little room.
    static func shortName(_ service: Service) -> String { home.cards.first { $0.slug == service.slug }?.title ?? service.name }
    static func area(_ slug: String) -> Area? { areas.first { $0.slug == slug } }

    /// The booking form's choice that fits a service, e.g. "Springs" for the torsion spring page.
    static func option(for service: Service) -> String {
        if let card = home.cards.first(where: { $0.slug == service.slug }), home.options.contains(card.title) { return card.title }
        return home.options.first { service.name.localizedCaseInsensitiveContains(String($0.dropLast($0.hasSuffix("s") ? 1 : 0))) } ?? home.options[0]
    }

    private static func load<T: Decodable>(_ name: String) -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { fatalError("\(name).json is not in the app") }
        do { return try JSONDecoder().decode(T.self, from: data) } catch { fatalError("\(name).json: \(error)") }
    }
}

enum Shop {
    static let name = "Best Choice Garage Doors"
    static let site = URL(string: "https://bcgd.jaybulb.com")!
    static let leads = URL(string: "https://api.jaybulb.com/rest/bcgd_leads")!
    static let phone = Site.home.phone
    static let tel = URL(string: "tel:\(Site.home.phone)")!
    static let email = Site.home.email
    static let mailto = URL(string: "mailto:\(Site.home.email)")!
    static let maps = URL(string: "https://maps.apple.com/?q=Best+Choice+Garage+Door+Services+Inc.+Langley+BC")!
    static let google = URL(string: "https://g.co/kgs/Hwo4qVZ")!
    static let yelp = URL(string: "https://yelp.com/biz/best-choice-garage-door-langley-2")!

    /// The accounts the website's footer links to.
    static let social: [(name: String, url: URL)] = Site.home.social.compactMap { link in
        guard let url = URL(string: link), let host = url.host else { return nil }
        let name = ["facebook.com": "Facebook", "instagram.com": "Instagram", "twitter.com": "X", "youtube.com": "YouTube"][host]
        return name.map { ($0, url) }
    }

    /// (604) 240-0180
    static var phoneText: String {
        let d = Array(phone)
        guard d.count == 10 else { return phone }
        return "(\(String(d[0..<3]))) \(String(d[3..<6]))-\(String(d[6..<10]))"
    }
}

extension String {
    /// The words of a scrap of HTML.
    var plain: String {
        replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&").replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
