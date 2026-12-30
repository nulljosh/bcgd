import SwiftUI

@main
struct BestChoiceWatchApp: App {
    var body: some Scene { WindowGroup { CallView() } }
}

/// One job on the wrist: get the door fixed. Call the shop, or pick the problem first so you know what to say.
struct CallView: View {
    private let number = "6042400180"
    private let shown = "(604) 240-0180"
    private let brand = Color(red: 0.16, green: 0.45, blue: 0.82)
    private let problems = [
        ("Door will not open or close", "door.garage.closed"),
        ("Broken spring or cable", "arrow.up.and.down"),
        ("Door is crooked or off track", "road.lanes"),
        ("Loud or noisy", "speaker.wave.3.fill"),
        ("Remote or keypad not working", "av.remote.fill"),
        ("Dented or damaged panel", "square.split.1x2.fill"),
        ("Yearly tune-up", "wrench.and.screwdriver.fill"),
    ]

    var body: some View {
        NavigationStack {
            List {
                call
                Section("What is wrong?") {
                    ForEach(problems, id: \.0) { words, symbol in
                        NavigationLink {
                            ScrollView {
                                VStack(spacing: 8) {
                                    Image(systemName: symbol).font(.title).foregroundStyle(brand)
                                    Text(words).font(.headline).multilineTextAlignment(.center)
                                    Text("Tell us this when we answer.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                                    call
                                }
                            }
                        } label: {
                            Label(words, systemImage: symbol)
                        }
                    }
                }
            }
            .navigationTitle("Best Choice")
        }
        .tint(brand)
    }

    private var call: some View {
        Link(destination: URL(string: "tel:\(number)")!) {
            VStack(spacing: 2) {
                Label("Call us", systemImage: "phone.fill").font(.headline)
                Text(shown).font(.footnote)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
