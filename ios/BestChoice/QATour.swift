#if DEBUG
import SwiftUI

/// `-dryRun YES -qaTour YES`: the app walks itself through its screens, to be filmed.
/// It refuses to run unless nothing can reach the shop.
extension Notification.Name {
    static let qaPush = Notification.Name("qaPush")
    static let qaBook = Notification.Name("qaBook")
}

enum QATour {
    @MainActor static func run(_ router: Router) async {
        guard UserDefaults.standard.bool(forKey: "qaTour"), Booking.isDryRun else { return }
        func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        func push(_ route: Route?) {
            NotificationCenter.default.post(name: .qaPush, object: route, userInfo: ["tab": router.tab])
        }

        await wait(3)
        // Home, top to bottom
        for _ in 0..<11 { scroll(0.75); await wait(1.5) }
        router.tab = .services; await wait(2)
        scroll(0.7); await wait(1.5)
        push(.service("garage-door-springs")); await wait(2.5)
        scroll(0.7); await wait(1.5)
        push(nil); await wait(1)

        // A made-up customer books a repair
        router.tab = .book; await wait(2)
        for (key, value) in [("book.name", "Sam Carter"), ("book.phone", "604 555 0142")] {
            for length in 1...value.count {
                UserDefaults.standard.set(String(value.prefix(length)), forKey: key)
                await wait(0.08)
            }
            await wait(0.6)
        }
        scroll(0.45); await wait(1)
        NotificationCenter.default.post(name: .qaBook, object: "Springs"); await wait(1.5)
        scroll(0.45); await wait(1)
        NotificationCenter.default.post(name: .qaBook, object: nil); await wait(3.5)

        router.tab = .tips; await wait(2)
        scroll(0.7); await wait(1.5)
        push(.page("/signs-of-garage-door-scam/")); await wait(3)
        scroll(0.8); await wait(1.5)
        scroll(0.8); await wait(1.5)
        push(nil); await wait(1)

        router.tab = .more; await wait(2)
        scroll(0.8); await wait(1.5)
        scroll(0.8); await wait(1.5)
        push(.reviews); await wait(2.5)
        scroll(0.8); await wait(2)
    }

    /// Glides the screen's main scroll view down by part of its height.
    @MainActor private static func scroll(_ part: CGFloat) {
        func all(_ view: UIView) -> [UIScrollView] {
            guard !view.isHidden, view.alpha > 0.01 else { return [] }
            return (view as? UIScrollView).map { [$0] } ?? [] + view.subviews.flatMap(all)
        }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        let tall = windows.flatMap(all).filter { $0.window != nil && $0.bounds.height > 300 && $0.contentSize.height > $0.bounds.height }
        guard let view = tall.last else { return }
        let bottom = view.contentSize.height + view.adjustedContentInset.bottom - view.bounds.height
        let y = min(bottom, view.contentOffset.y + view.bounds.height * part)
        UIView.animate(withDuration: 1.1, delay: 0, options: .curveEaseInOut) { view.contentOffset.y = y }
    }
}
#endif
