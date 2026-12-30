import SwiftUI

@main
struct BCGDWatchApp: App {
    var body: some Scene {
        WindowGroup {
            GlanceView(title: "Today", empty: "Open Best Choice on your iPhone to see today's jobs here.", tint: .orange)
        }
    }
}
