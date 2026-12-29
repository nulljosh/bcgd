#if targetEnvironment(macCatalyst)
import SwiftUI

// The Mac's own layout: a wide window with the steps down the side, not a phone on a desk.

struct MacWindow: View {
    @EnvironmentObject private var flow: Flow
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        HStack(spacing: 0) {
            Sidebar().frame(width: 248)
            Rectangle().fill(Color.black.opacity(0.1)).frame(width: 1).ignoresSafeArea()
            CurrentScreen()
                .id(flow.step)
                .transition(.opacity)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.white.ignoresSafeArea())
        .animation(still ? nil : .easeInOut(duration: 0.2), value: flow.step)
        .onAppear(perform: setUpWindow)
    }

    /// Opens wide, can be made bigger, and lets the sidebar run up behind the window's buttons.
    private func setUpWindow() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.titlebar?.titleVisibility = .hidden
            scene.titlebar?.toolbar = nil
            // Pin the opening size, then let go of it. Asking for a size alone is ignored on macOS 13.
            let opening = CGSize(width: 1000, height: 700)
            scene.sizeRestrictions?.minimumSize = opening
            scene.sizeRestrictions?.maximumSize = opening
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                scene.sizeRestrictions?.minimumSize = CGSize(width: 860, height: 600)
                scene.sizeRestrictions?.maximumSize = CGSize(width: 1600, height: 1200)
            }
        }
    }
}

private struct Sidebar: View {
    @EnvironmentObject private var flow: Flow
    private let steps: [(step: Flow.Step, words: String, symbol: String)] = [
        (.start, "Start", "house"),
        (.what, "What is wrong", "door.garage.closed"),
        (.who, "Who to call", "person"),
        (.check, "Check and send", "paperplane"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(height: 64)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 24)
                .accessibilityLabel(Shop.name)
            ForEach(steps, id: \.step) { row($0.step, $0.words, $0.symbol) }
            Spacer(minLength: 16)
            Text("Need us now?").font(.words(13, .footnote))
            Text(Shop.phoneText).font(.strong(18)).foregroundStyle(Color.brand).textSelection(.enabled)
            Text("Day or night").font(.words(13, .footnote))
        }
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.page.ignoresSafeArea())
    }

    private func row(_ step: Flow.Step, _ words: String, _ symbol: String) -> some View {
        let here = flow.step == step
        // You can click back to a step you have done, never ahead.
        let open = flow.step != .done && step.order < flow.step.order
        return Button { flow.step = step } label: {
            HStack(spacing: 8) {
                Image(systemName: symbol).frame(width: 24).accessibilityHidden(true)
                Text(words).font(here ? .strong(15) : .words(15))
                Spacer(minLength: 0)
                if flow.step.order > step.order { Image(systemName: "checkmark").font(.footnote.weight(.semibold)).accessibilityLabel("Done") }
            }
            .foregroundStyle(here ? Color.white : open ? Color.brand : Color.ink.opacity(flow.step == .done ? 1 : 0.7))
            .padding(.horizontal, 8)
            .frame(height: 36)
            .background(here ? Color.brand : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(open)
        .accessibilityAddTraits(here ? .isSelected : [])
    }
}

private extension Flow.Step {
    var order: Int { [.start, .what, .who, .check, .done].firstIndex(of: self) ?? 0 }
}
#endif
