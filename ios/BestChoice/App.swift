import SwiftUI

@main
struct BestChoiceApp: App {
    @StateObject private var router: Router

    init() {
        Typeface.register()
        #if DEBUG
        QA.reset()
        #endif
        _router = StateObject(wrappedValue: Router())
        let bar = UITabBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = .white
        UITabBar.appearance().standardAppearance = bar
        UITabBar.appearance().scrollEdgeAppearance = bar
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = .white
        nav.shadowColor = .clear
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: $router.tab) {
                Stack(tab: .home) { HomeView() }
                    .tabItem { Label("Home", systemImage: "house.fill") }.tag(Router.Tab.home)
                Stack(tab: .services) { ServicesView() }
                    .tabItem { Label("Services", systemImage: "wrench.and.screwdriver.fill") }.tag(Router.Tab.services)
                Stack(tab: .book) { BookView() }
                    .tabItem { Label("Book", systemImage: "calendar") }.tag(Router.Tab.book)
                Stack(tab: .tips) { TipsView() }
                    .tabItem { Label("Tips", systemImage: "lightbulb.fill") }.tag(Router.Tab.tips)
                Stack(tab: .more) { MoreView() }
                    .tabItem { Label("Contact", systemImage: "phone.fill") }.tag(Router.Tab.more)
            }
            .tint(.teal)
            .environmentObject(router)
            // The website is light only; the app wears the same clothes.
            .preferredColorScheme(.light)
            #if targetEnvironment(macCatalyst)
            .onAppear(perform: phoneSizedWindow)
            #endif
            #if DEBUG
            .task { await QATour.run(router) }
            #endif
        }
    }

    #if targetEnvironment(macCatalyst)
    /// On a Mac, keep the window the shape of a phone.
    private func phoneSizedWindow() {
        let size = CGSize(width: 430, height: 900)
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.sizeRestrictions?.minimumSize = size
            scene.sizeRestrictions?.maximumSize = size
        }
    }
    #endif
}

/// Where a tap goes. One list for every tab, so a town or a service opens the same way anywhere.
enum Route: Hashable {
    case service(String)
    case area(String)
    case page(String)
    case reviews
}

final class Router: ObservableObject {
    enum Tab: String, Hashable { case home, services, book, tips, more }
    @Published var tab: Tab = .home
    /// What the booking form should have picked when it opens.
    @Published var wanted: String?
    /// Counts "Book a service" taps, so a form showing its thank-you goes back to a blank form.
    @Published private(set) var asked = 0

    init() {
        #if DEBUG
        if let tab = QA.tab { self.tab = tab }
        #endif
    }

    func book(_ service: String? = nil) {
        wanted = service
        asked += 1
        tab = .book
    }
}

/// Lets something deeper in a tab open a route, e.g. a link tapped inside one of his pages.
private struct PushKey: EnvironmentKey {
    static let defaultValue: (Route) -> Void = { _ in }
}

extension EnvironmentValues {
    var push: (Route) -> Void {
        get { self[PushKey.self] }
        set { self[PushKey.self] = newValue }
    }
}

/// A tab's navigation stack: a call button on top and the shared destinations.
struct Stack<Content: View>: View {
    let tab: Router.Tab
    @ViewBuilder var content: Content
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            content
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { CallItem() }
                .navigationDestination(for: Route.self) { route in
                    Group {
                        switch route {
                        case .service(let slug): ServiceView(slug: slug)
                        case .area(let slug): AreaView(slug: slug)
                        case .page(let path): PageView(path: path)
                        case .reviews: ReviewsView()
                        }
                    }
                    .toolbar { CallItem() }
                }
        }
        .environment(\.push, { path.append($0) })
        #if DEBUG
        .onAppear { if path.isEmpty, tab == QA.tab ?? .home, let route = QA.open { path = [route] } }
        .onReceive(NotificationCenter.default.publisher(for: .qaPush)) { note in
            guard note.userInfo?["tab"] as? Router.Tab == tab else { return }
            if let route = note.object as? Route { path.append(route) } else { path = [] }
        }
        #endif
    }
}

struct CallItem: ToolbarContent {
    var body: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Link(destination: Shop.tel) {
                Image(systemName: "phone.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.charcoal, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Call \(Shop.phoneText)")
        }
    }
}

/// The charcoal oval, as in the site's header.
struct Logo: View {
    var height: CGFloat = 34
    var body: some View {
        SitePhoto(path: "bcgd-logo.png")
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel(Shop.name)
    }
}

#if DEBUG
/// For screenshots and tests: -dryRun YES starts clean and sends nothing; -qaTab services,
/// -qaOpen service:garage-door-springs (or area:langley, page:/about-us/, reviews) and
/// -qaScroll why open a particular place.
enum QA {
    private static var defaults: UserDefaults { .standard }

    static func reset() {
        guard defaults.bool(forKey: "dryRun") else { return }
        for key in ["book.name", "book.phone", "book.email", "requests"] { defaults.removeObject(forKey: key) }
    }

    static var tab: Router.Tab? { defaults.string(forKey: "qaTab").flatMap(Router.Tab.init(rawValue:)) }
    static var scroll: String? { defaults.string(forKey: "qaScroll") }
    static var open: Route? {
        guard let text = defaults.string(forKey: "qaOpen") else { return nil }
        let parts = text.split(separator: ":", maxSplits: 1).map(String.init)
        switch (parts.first, parts.count > 1 ? parts[1] : "") {
        case ("service", let slug): return .service(slug)
        case ("area", let slug): return .area(slug)
        case ("page", let path): return .page(path)
        case ("reviews", _): return .reviews
        default: return nil
        }
    }
}
#endif

extension View {
    /// Debug builds only: jump to the section named by -qaScroll, for screenshots.
    func qaScroll(_ proxy: ScrollViewProxy) -> some View {
        #if DEBUG
        onAppear {
            guard let id = QA.scroll else { return }
            // Twice: the first jump lays out the grids it passes, the second lands where it should.
            for wait in [0.5, 1.5] { DispatchQueue.main.asyncAfter(deadline: .now() + wait) { proxy.scrollTo(id, anchor: .top) } }
        }
        #else
        self
        #endif
    }
}
