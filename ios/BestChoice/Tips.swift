import SwiftUI
import WebKit

/// His blog, newest first.
struct TipsView: View {
    @State private var search = ""

    private var posts: [Page] {
        let q = search.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? Site.posts : Site.posts.filter {
            $0.h1.localizedCaseInsensitiveContains(q) || ($0.description ?? "").localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(posts) { post in
                    NavigationLink(value: Route.page(post.path)) { PostRow(post: post) }.buttonStyle(.plain)
                }
                if posts.isEmpty {
                    Text("No tips match that.").font(.copy()).foregroundStyle(Color.charcoal).padding(.top, 24)
                }
            }
            .padding(20)
        }
        .background(Color.white)
        .navigationTitle("Tips")
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search the tips")
    }
}

private struct PostRow: View {
    let post: Page

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let image = post.image {
                SitePhoto(path: "wp/\(image)")
                    .scaledToFill()
                    .frame(width: 96, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(post.h1).font(.subhead(19)).foregroundStyle(Color.deep).multilineTextAlignment(.leading)
                if let day = post.day { Text(day).font(.copy(13, relativeTo: .footnote)).foregroundStyle(Color.charcoal) }
            }
            Spacer(minLength: 0)
        }
        .siteCard()
    }
}

/// One of his pages or posts, laid out with the site's type and colours. The words, pictures
/// and fonts all ship in the app, so it reads the same with no signal in a garage.
struct PageView: View {
    @EnvironmentObject private var router: Router
    @Environment(\.push) private var push
    @Environment(\.dynamicTypeSize) private var typeSize
    let path: String

    var body: some View {
        Group {
            if let page = Site.pages[path] {
                VStack(spacing: 0) {
                    // The id reloads the words when the phone's text size changes.
                    Article(html: Self.html(page), go: follow).id(typeSize)
                    // Side by side, Call takes only what it needs; at the largest text sizes they stack.
                    let stacked = typeSize.isAccessibilitySize
                    let bar = stacked ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                    bar {
                        Link(destination: Shop.tel) { Label("Call", systemImage: "phone.fill") }
                            .buttonStyle(Capsule50(fill: .charcoal))
                            .fixedSize(horizontal: !stacked, vertical: false)
                        Button { router.book() } label: { Label("Book a service", systemImage: "calendar") }
                            .buttonStyle(Capsule50(fill: .teal))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .overlay(alignment: .top) { Rectangle().fill(Color.surface).frame(height: 1) }
                }
                // The page opens with its own heading; a long one would only be cut off up here.
                .navigationTitle(page.kind == "post" ? "Tips" : "")
            } else {
                // A page the app does not carry: send them to the website.
                VStack(spacing: 16) {
                    Text("This page lives on our website.").font(.copy()).foregroundStyle(Color.charcoal)
                    Link("Open the website", destination: Shop.site.appendingPathComponent(path)).buttonStyle(Capsule50(fill: .teal))
                }
                .padding(20)
            }
        }
        .background(Color.white)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func follow(_ link: ArticleLink) {
        switch link {
        case .screen(let route): push(route)
        case .book: router.book()
        case .home: router.tab = .home
        }
    }

    static func html(_ page: Page) -> String {
        let esc = { (s: String) in s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: "\"", with: "&quot;") }
        let top = [
            "<h1>\(esc(page.h1))</h1>",
            page.kind == "post" ? page.day.map { "<p class=\"date\">\($0)</p>" } : nil,
            page.image.map { "<img class=\"lead\" src=\"img/wp/\($0)\" alt=\"\(esc(page.alt ?? ""))\">" },
        ].compactMap { $0 }.joined()
        // Root-relative picture links become paths inside the app.
        // and links to his other pages get a full address, which the Coordinator turns back into screens.
        let body = page.body.replacingOccurrences(of: "src=\"/img/", with: "src=\"img/")
            .replacingOccurrences(of: "href=\"/", with: "href=\"\(Shop.site.absoluteString)/")
        // Follow the phone's text size; everything else is measured from this.
        let size = Int(UIFontMetrics(forTextStyle: .body).scaledValue(for: 17).rounded())
        return """
        <!doctype html><html lang="en"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
        <style>
        @font-face { font-family: 'Choice Display'; font-weight: 700; src: url(fonts/ChoiceDisplay-Bold.woff2) format('woff2'); }
        @font-face { font-family: 'Choice Display'; font-weight: 600; src: url(fonts/ChoiceDisplay-SemiBold.woff2) format('woff2'); }
        @font-face { font-family: 'Open Sans'; font-weight: 300 800; src: url(fonts/OpenSans.woff2) format('woff2'); }
        * { box-sizing: border-box; }
        html { -webkit-text-size-adjust: 100%; }
        body { margin: 0; padding: 20px 20px 32px; font: \(size)px/1.6 'Open Sans', sans-serif; color: #3A3E40; background: #fff; overflow-wrap: break-word; }
        h1, h2, h3 { font-family: 'Choice Display', sans-serif; line-height: 1.15; margin: 1.4em 0 .5em; }
        h1 { font-size: 2em; font-weight: 700; color: #1B5959; margin-top: 0; }
        h2 { font-size: 1.6em; font-weight: 700; color: #134040; }
        h3 { font-size: 1.3em; font-weight: 600; color: #134040; }
        p, ul, ol { margin: 0 0 1em; }
        ul, ol { padding-left: 1.3em; }
        li { margin-bottom: .4em; }
        a { color: #1B5959; font-weight: 600; }
        .date { font-size: .84em; color: #3A3E40; margin-top: -.3em; }
        img { max-width: 100%; height: auto; border-radius: 12px; display: block; margin: 0 0 1em; }
        table { width: 100%; border-collapse: collapse; font-size: .9em; margin: 0 0 1em; display: block; overflow-x: auto; }
        td, th { border: 1px solid #8DA6A6; padding: 8px 10px; vertical-align: top; text-align: left; }
        tr:first-child td { background: #F2F2F2; font-weight: 600; }
        details { background: #F2F2F2; border-radius: 12px; border-bottom: 3px solid #134040; padding: 0 16px; margin: 0 0 10px; }
        summary { font-weight: 600; color: #134040; padding: 14px 0; cursor: pointer; }
        details > :last-child { padding-bottom: 14px; margin-bottom: 0; }
        </style></head><body>\(top)\(body)</body></html>
        """
    }
}

/// Where a tapped link on one of his pages leads inside the app.
enum ArticleLink {
    case screen(Route)
    case book, home

    /// Nil for anything that is not one of his addresses.
    static func path(of url: URL) -> String? {
        ["bcgd.jaybulb.com", "bcgaragedoors.ca", "www.bcgaragedoors.ca"].contains(url.host ?? "") ? url.path : nil
    }

    static func match(_ raw: String) -> ArticleLink? {
        var path = raw.hasPrefix("/") ? raw : "/" + raw
        if !path.hasSuffix("/") { path += "/" }
        let slug = path.split(separator: "/").last.map(String.init) ?? ""
        if path == "/" { return .home }
        // His contact page promises a form; ours is the Book tab.
        if path == "/contact/" { return .book }
        if path == "/reviews/" { return .screen(.reviews) }
        if Site.service(slug) != nil && path == "/\(slug)/" { return .screen(.service(slug)) }
        if Site.pages[path] != nil { return .screen(.page(path)) }
        return nil
    }
}

/// The web view under PageView. A link to another page of his opens in the app; anything else leaves it.
private struct Article: UIViewRepresentable {
    let html: String
    let go: (ArticleLink) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(go: go) }

    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        view.navigationDelegate = context.coordinator
        view.isOpaque = false
        view.backgroundColor = .white
        view.scrollView.backgroundColor = .white
        view.loadHTMLString(html, baseURL: Bundle.main.resourceURL)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let go: (ArticleLink) -> Void
        init(go: @escaping (ArticleLink) -> Void) { self.go = go }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard action.navigationType == .linkActivated, let url = action.request.url else { return decisionHandler(.allow) }
            decisionHandler(.cancel)
            if let path = ArticleLink.path(of: url), let link = ArticleLink.match(path) {
                go(link)
            } else {
                // Phone, email, maps, outside sites, and his files (a coupon PDF) as they are written.
                UIApplication.shared.open(url)
            }
        }
    }
}
