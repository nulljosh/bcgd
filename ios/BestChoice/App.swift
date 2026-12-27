import SwiftUI

@main
struct BestChoiceApp: App {
    @State private var router = Router()

    init() {
        Typeface.register()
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
                Stack { HomeView() }
                    .tabItem { Label("Home", systemImage: "house.fill") }.tag(Router.Tab.home)
                Stack { ServicesView() }
                    .tabItem { Label("Services", systemImage: "wrench.and.screwdriver.fill") }.tag(Router.Tab.services)
                Stack { BookView() }
                    .tabItem { Label("Book", systemImage: "calendar") }.tag(Router.Tab.book)
                Stack { TipsView() }
                    .tabItem { Label("Tips", systemImage: "lightbulb.fill") }.tag(Router.Tab.tips)
                Stack { MoreView() }
                    .tabItem { Label("Contact", systemImage: "phone.fill") }.tag(Router.Tab.more)
            }
            .tint(.teal)
            .environment(router)
            // The website is light only; the app wears the same clothes.
            .preferredColorScheme(.light)
        }
    }
}

/// Where a tap goes. One list for every tab, so a town or a service opens the same way anywhere.
enum Route: Hashable {
    case service(String)
    case area(String)
    case page(String)
    case reviews
}

@Observable
final class Router {
    enum Tab: Hashable { case home, services, book, tips, more }
    var tab: Tab = .home
    /// What the booking form should have picked when it opens.
    var wanted: String?

    func book(_ service: String? = nil) {
        wanted = service
        tab = .book
    }
}

/// A tab's navigation stack: the logo on top, a call button, and the shared destinations.
struct Stack<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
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
    }
}

struct CallItem: ToolbarContent {
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Link(destination: Shop.tel) {
                Image(systemName: "phone.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.charcoal, in: Circle())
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
