import CoreText
import SwiftUI

// One job: get the door fixed. Call, or book in three steps. Nothing else.

@main
struct BestChoiceApp: App {
    @StateObject private var flow: Flow

    init() {
        Font.loadBrand()
        #if DEBUG
        QA.reset()
        #endif
        _flow = StateObject(wrappedValue: Flow())
    }

    var body: some Scene {
        WindowGroup {
            root
                .environmentObject(flow)
                .tint(.brand)
                .font(.words(18))
                .foregroundStyle(Color.ink)
                // The shop's website is light only; the app wears the same clothes.
                .preferredColorScheme(.light)
                #if DEBUG
                .task { await QATour.run(flow) }
                #endif
        }
    }

    @ViewBuilder private var root: some View {
        #if targetEnvironment(macCatalyst)
        if Shop.onMac { MacWindow() } else { RootView().onAppear(perform: phoneSizedWindow) }
        #else
        RootView()
        #endif
    }

    #if targetEnvironment(macCatalyst)
    private func phoneSizedWindow() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.sizeRestrictions?.minimumSize = CGSize(width: 440, height: 800)
            scene.sizeRestrictions?.maximumSize = CGSize(width: 440, height: 800)
        }
    }
    #endif
}

enum Shop {
    #if targetEnvironment(macCatalyst) && DEBUG
    /// -phone YES shows the iPhone's screens in a small window, to film them without an iPhone.
    static let onMac = !UserDefaults.standard.bool(forKey: "phone")
    #elseif targetEnvironment(macCatalyst)
    static let onMac = true
    #else
    static let onMac = false
    #endif
    static let name = "Best Choice Garage Doors"
    static let phone = "6042400180"
    static let phoneText = "(604) 240-0180"
    static let tel = URL(string: "tel:\(phone)")!
    static let privacy = URL(string: "https://bcgd.jaybulb.com/privacy")!
    /// The same place the website's booking form sends to.
    static let leads = URL(string: "https://api.jaybulb.com/rest/bcgd_leads")!
}

// The shop's own colours and type, the same as brand/tokens.css.
extension Color {
    /// Teal: headings, buttons, links.
    static let brand = Color(red: 0x1B / 255, green: 0x59 / 255, blue: 0x59 / 255)
    /// Deep teal: second headings.
    static let deep = Color(red: 0x13 / 255, green: 0x40 / 255, blue: 0x40 / 255)
    /// Charcoal: words.
    static let ink = Color(red: 0x3A / 255, green: 0x3E / 255, blue: 0x40 / 255)
    static let sage = Color(red: 0x8D / 255, green: 0xA6 / 255, blue: 0xA6 / 255)
    static let page = Color(red: 0xF2 / 255, green: 0xF2 / 255, blue: 0xF2 / 255)
    static let alert = Color(red: 0x9E / 255, green: 0x1C / 255, blue: 0x1C / 255)
}

extension Font {
    /// Best Choice Sans: the shop's heading letters blended with a San Francisco look-alike. Grows with the reader's text size, like the two below.
    static func head(_ size: CGFloat, _ style: TextStyle = .largeTitle) -> Font { .custom("BestChoiceSans-Bold", size: size, relativeTo: style) }
    /// The text weights of the same blend.
    static func words(_ size: CGFloat, _ style: TextStyle = .body) -> Font { .custom("BestChoiceSans-Regular", size: size, relativeTo: style) }
    static func strong(_ size: CGFloat, _ style: TextStyle = .body) -> Font { .custom("BestChoiceSans-SemiBold", size: size, relativeTo: style) }

    static func loadBrand() {
        for name in ["BestChoiceSans-Bold", "BestChoiceSans-Regular", "BestChoiceSans-SemiBold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf"),
                  CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) else {
                assertionFailure("Missing font \(name)")
                continue
            }
        }
    }
}

// MARK: - Glass

extension View {
    /// Liquid Glass on iOS and macOS 26, frosted material on anything older.
    @ViewBuilder func glass<S: Shape>(_ shape: S) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macCatalyst 26.0, *) {
            glassEffect(.regular, in: shape)
        } else {
            frosted(shape)
        }
        #else
        frosted(shape)
        #endif
    }

    private func frosted<S: Shape>(_ shape: S) -> some View {
        background(.ultraThinMaterial, in: shape).overlay(shape.stroke(Color.black.opacity(0.08), lineWidth: 1))
    }
}

/// The one button: full width, tall, hard to miss. The quiet one is for the second choice.
struct Big: ButtonStyle {
    var quiet = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.strong(Shop.onMac ? 16 : 19))
            .multilineTextAlignment(.center)
            .foregroundStyle(quiet ? Color.brand : .white)
            .padding(.horizontal, Shop.onMac ? 24 : 16)
            .padding(.vertical, 8)
            // Full width under a thumb; the size of its words under a mouse.
            .frame(minWidth: Shop.onMac ? 120 : nil, maxWidth: Shop.onMac ? nil : .infinity, minHeight: Shop.onMac ? 44 : 64)
            .background(quiet ? Color.brand.opacity(0.12) : Color.brand, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - The frame around every screen

/// A floating bar on top (back, where you are, call) and the screen's button floating below.
struct RootView: View {
    @EnvironmentObject private var flow: Flow
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        CurrentScreen()
            .id(flow.step)
            .transition(.opacity)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.page.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) { TopBar().frame(maxWidth: 560) }
            .animation(still ? nil : .easeInOut(duration: 0.2), value: flow.step)
    }

}

struct CurrentScreen: View {
    @EnvironmentObject private var flow: Flow

    var body: some View {
        switch flow.step {
        case .start: StartScreen()
        case .what: WhatScreen()
        case .who: WhoScreen()
        case .check: CheckScreen()
        case .done: DoneScreen()
        }
    }
}

private struct TopBar: View {
    @EnvironmentObject private var flow: Flow

    var body: some View {
        HStack(spacing: 8) {
            if let back = flow.previous {
                Button { flow.step = back } label: {
                    Label("Back", systemImage: "chevron.left")
                        .font(.strong(17))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.brand)
            } else {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 44)
                    .padding(.leading, 8)
                    .accessibilityLabel(Shop.name)
            }
            Spacer(minLength: 0)
            if let number = flow.step.number {
                Text("Step \(number) of 3").font(.strong(17)).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            Link(destination: Shop.tel) {
                Label("Call", systemImage: "phone.fill")
                    .font(.strong(17))
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .background(Color.brand.opacity(0.12), in: Capsule())
                    .contentShape(Capsule())
            }
            // Without this a Mac draws its own grey button around it.
            .buttonStyle(.plain)
            .accessibilityLabel("Call \(Shop.phoneText)")
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(8)
        .glass(Capsule())
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}

/// A scrolling screen with its button (if any) floating in glass at the bottom.
struct Screen<Content: View, Actions: View>: View {
    @EnvironmentObject private var flow: Flow
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
        if Shop.onMac { mac } else { phone }
    }

    /// Like a Mac assistant: the page, then Back on the left and the next step on the right.
    private var mac: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) { content }
                    .padding(.horizontal, 40)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 840, alignment: .leading)
                    .frame(maxWidth: .infinity)
            }
            Rectangle().fill(Color.black.opacity(0.1)).frame(height: 1)
            HStack(spacing: 8) {
                if let back = flow.previous { Button("Back") { flow.step = back }.buttonStyle(Big(quiet: true)) }
                Spacer(minLength: 0)
                actions
            }
            .padding(.horizontal, 24)
            .frame(height: 76)
        }
    }

    private var phone: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) { content }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if Actions.self != EmptyView.self {
                VStack(spacing: 8) { actions }
                    .padding(12)
                    .glass(RoundedRectangle(cornerRadius: 44, style: .continuous))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            }
        }
    }
}

extension Screen where Actions == EmptyView {
    init(@ViewBuilder content: () -> Content) {
        self.init(content: content, actions: { EmptyView() })
    }
}

struct Title: View {
    let text: String
    var under: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.head(Shop.onMac ? 36 : 40)).foregroundStyle(Color.brand).accessibilityAddTraits(.isHeader)
            if let under { Text(under) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Shop.onMac ? Color.page : .white, in: RoundedRectangle(cornerRadius: Shop.onMac ? 12 : 20, style: .continuous))
    }
}
