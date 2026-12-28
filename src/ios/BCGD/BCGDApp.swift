import SwiftUI
import LocalAuthentication

@main
struct BCGDApp: App {
    @State private var store: Store
    @State private var account: Account
    @State private var unlocked = false
    @State private var tab = 0
    @State private var signingIn = false
    /// Which side of the app is open: the shop's stock and jobs, or a customer booking a visit.
    @AppStorage("inShop") private var inShop = false

    init() {
        // Anyone already keeping stock here goes on opening straight to it.
        let kept = UserDefaults.standard.data(forKey: "bcgd.store") != nil
        let store = Store()
        let account = Account(store: store)
        _store = State(initialValue: store)
        _account = State(initialValue: account)
        _inShop = AppStorage(wrappedValue: kept || account.signedIn, "inShop")
        Font.loadBrand()
        #if DEBUG
        QA.reset()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if !inShop {
                    BookingView()
                        .environment(\.shopSignIn) { if account.signedIn { inShop = true } else { signingIn = true } }
                        .sheet(isPresented: $signingIn, onDismiss: { if account.signedIn { unlocked = true; inShop = true } }) {
                            SignInSheet().environment(account)
                        }
                } else if unlocked {
                    TabView(selection: $tab) {
                        TodayView()
                            .tabItem { Label("Today", systemImage: "sun.max") }.tag(0)
                        DashboardView()
                            .tabItem { Label("Dashboard", systemImage: "square.grid.2x2") }.tag(1)
                        InventoryView()
                            .tabItem { Label("Inventory", systemImage: "shippingbox") }.tag(2)
                        JobsView()
                            .tabItem { Label("Jobs", systemImage: "list.clipboard") }.tag(3)
                        SettingsView()
                            .tabItem { Label("Settings", systemImage: "gearshape") }.tag(4)
                    }
                    .tint(.doorstock)
                    .environment(store)
                    .environment(account)
                    #if DEBUG
                    .task { await QATour.run(store, account, tab: $tab) }
                    #endif
                    // ponytail: poll every 30 s while open; a push channel can replace it if the crew grows
                    .task {
                        while !Task.isCancelled {
                            if account.signedIn { try? await account.refreshShop() }
                            try? await Task.sleep(for: .seconds(30))
                        }
                    }
                } else {
                    LockScreen(unlocked: $unlocked)
                }
            }
            .task(id: inShop) { if inShop, !unlocked { authenticate() } }
            // The shop's website is light only, and so are its booking screens.
            .preferredColorScheme(inShop ? nil : .light)
        }
    }

    private func authenticate() {
        #if DEBUG
        tab = UserDefaults.standard.integer(forKey: "qaTab") // screenshots: launch with -qaTab 2 to open Inventory
        if UserDefaults.standard.bool(forKey: "skipLock") { unlocked = true; return } // QA on a simulator with someone else's passcode
        #endif
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            unlocked = true // ponytail: no passcode/biometrics set on device, don't lock the shop out
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock the shop") { success, _ in
            DispatchQueue.main.async { unlocked = success }
        }
    }
}

// MARK: - Lock screen

private struct LockScreen: View {
    @Binding var unlocked: Bool
    @AppStorage("inShop") private var inShop = true

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.shield")
                .font(.system(size: 44))
                .foregroundStyle(Color.doorstock)
            Text("The shop is locked")
                .font(.headline)
            Button("Unlock") {
                let context = LAContext()
                context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock the shop") { success, _ in
                    DispatchQueue.main.async { unlocked = success }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.doorstock)
            Button("Book a visit instead") { inShop = false }
                .tint(.doorstock)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
