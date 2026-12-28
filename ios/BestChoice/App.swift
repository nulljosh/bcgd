import SwiftUI

// One job: get the door fixed. Call, or book in three steps. Nothing else.

@main
struct BestChoiceApp: App {
    @StateObject private var flow: Flow

    init() {
        #if DEBUG
        QA.reset()
        #endif
        _flow = StateObject(wrappedValue: Flow())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(flow)
                .tint(.brand)
                // The shop's website is light only; the app wears the same clothes.
                .preferredColorScheme(.light)
                #if targetEnvironment(macCatalyst)
                .onAppear(perform: phoneSizedWindow)
                #endif
                #if DEBUG
                .task { await QATour.run(flow) }
                #endif
        }
    }

    #if targetEnvironment(macCatalyst)
    /// On a Mac, keep the window the shape of a phone.
    private func phoneSizedWindow() {
        let size = CGSize(width: 430, height: 860)
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.sizeRestrictions?.minimumSize = size
            scene.sizeRestrictions?.maximumSize = size
        }
    }
    #endif
}

enum Shop {
    static let name = "Best Choice Garage Doors"
    static let phone = "6042400180"
    static let phoneText = "(604) 240-0180"
    static let tel = URL(string: "tel:\(phone)")!
    static let privacy = URL(string: "https://bcgd.jaybulb.com/privacy")!
    /// The same place the website's booking form sends to.
    static let leads = URL(string: "https://api.jaybulb.com/rest/bcgd_leads")!
}

extension Color {
    static let brand = Color(red: 0x1B / 255, green: 0x59 / 255, blue: 0x59 / 255)
    static let page = Color(red: 0xF2 / 255, green: 0xF4 / 255, blue: 0xF7 / 255)
    static let alert = Color(red: 0x9E / 255, green: 0x1C / 255, blue: 0x1C / 255)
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
            .font(.title3.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(quiet ? Color.brand : .white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(quiet ? Color.brand.opacity(0.12) : Color.brand, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - The frame around every screen

/// A floating bar on top (back, where you are, call) and the screen's button floating below.
struct RootView: View {
    @EnvironmentObject private var flow: Flow
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        screen
            .id(flow.step)
            .transition(.opacity)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.page.ignoresSafeArea())
            .safeAreaInset(edge: .top, spacing: 0) { TopBar().frame(maxWidth: 560) }
            .animation(still ? nil : .easeInOut(duration: 0.2), value: flow.step)
    }

    @ViewBuilder private var screen: some View {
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
                        .font(.body.weight(.semibold))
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
                Text("Step \(number) of 3").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            Link(destination: Shop.tel) {
                Label("Call", systemImage: "phone.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                    .background(Color.brand, in: Capsule())
            }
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
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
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
                    .glass(RoundedRectangle(cornerRadius: 32, style: .continuous))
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
            Text(text).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            if let under { Text(under).font(.title3).foregroundStyle(.secondary) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
