#if DEBUG
import SwiftUI

/// `-skipLock YES -qaTour YES`: the app walks its own screens with the demo data, to be filmed.
/// Refuses on a signed-in shop: it moves a job and changes stock.
@MainActor
enum QATour {
    static func run(_ store: Store, _ account: Account, tab: Binding<Int>) async {
        guard UserDefaults.standard.bool(forKey: "qaTour"), !account.signedIn else { return }
        func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

        await wait(3); scroll(); await wait(2)
        tab.wrappedValue = 1; await wait(2.5); scroll(); await wait(2); scroll(); await wait(2)
        tab.wrappedValue = 2; await wait(2)
        if let part = store.parts.first(where: { $0.category == "Cables" }) {
            for delta in [1, 1, -1] { store.adjust(part.id, by: delta, reason: "Counted"); await wait(0.8) }
        }
        scroll(); await wait(2)
        tab.wrappedValue = 3; await wait(2.5)
        if let lead = store.jobs.first(where: { $0.status == .lead }) { withAnimation { store.advance(lead.id) } }
        await wait(3)
        tab.wrappedValue = 4; await wait(2)
        tab.wrappedValue = 0; await wait(2)
    }

    private static func scroll() {
        func all(_ view: UIView) -> [UIScrollView] {
            guard !view.isHidden, view.alpha > 0.01 else { return [] }
            if let scroll = view as? UIScrollView { return [scroll] }
            return view.subviews.flatMap(all)
        }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let view = windows.flatMap(all).last(where: { $0.bounds.height > 300 && $0.contentSize.height > $0.bounds.height }) else { return }
        let bottom = view.contentSize.height + view.adjustedContentInset.bottom - view.bounds.height
        let y = min(bottom, view.contentOffset.y + view.bounds.height * 0.7)
        UIView.animate(withDuration: 1.1, delay: 0, options: .curveEaseInOut) { view.contentOffset.y = y }
    }
}
#endif
