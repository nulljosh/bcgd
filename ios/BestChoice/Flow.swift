import SwiftUI

/// What can be wrong, in a customer's words, and the name the website's form gives it.
struct Problem: Identifiable, Equatable {
    let words: String
    let service: String
    let symbol: String
    var id: String { words }

    static let all = [
        Problem(words: "Door will not open or close", service: "Emergency Repair", symbol: "door.garage.closed"),
        Problem(words: "Broken spring or cable", service: "Springs", symbol: "arrow.up.and.down"),
        Problem(words: "Door is crooked or off track", service: "Track", symbol: "road.lanes"),
        Problem(words: "Loud or noisy", service: "Rollers", symbol: "speaker.wave.3.fill"),
        Problem(words: "Remote or keypad not working", service: "Clickers", symbol: "av.remote.fill"),
        Problem(words: "Dented or damaged panel", service: "Panels", symbol: "square.split.1x2.fill"),
        Problem(words: "Yearly tune-up", service: "Maintenance", symbol: "wrench.and.screwdriver.fill"),
        Problem(words: "Something else", service: "Garage Door Repair", symbol: "questionmark"),
    ]
}

final class Flow: ObservableObject {
    enum Step: String {
        case start, what, who, check, done
        var number: Int? {
            switch self {
            case .what: 1
            case .who: 2
            case .check: 3
            case .start, .done: nil
            }
        }
    }

    @Published var step: Step = .start
    @Published var problem: Problem?
    @Published var note = ""

    var previous: Step? {
        switch step {
        case .what: .start
        case .who: .what
        case .check: .who
        case .start, .done: nil
        }
    }

    init() {
        #if DEBUG
        if let step = QA.step {
            self.step = step
            if step == .check { problem = Problem.all[1] }
        }
        #endif
    }

    func startOver() {
        problem = nil
        note = ""
        step = .start
    }
}

// MARK: - Start

struct StartScreen: View {
    @EnvironmentObject private var flow: Flow
    private let how = [Shop.onMac ? "Pick what is wrong" : "Tap what is wrong", "Type your name and phone number", "We call you back"]

    var body: some View {
        if Shop.onMac { mac } else { phone }
    }

    private var mac: some View {
        Screen {
            Title(text: "Garage door broken?", under: "We fix it, day or night. Langley and the Lower Mainland.")
                .padding(.top, 136)
            HStack(alignment: .top, spacing: 16) {
                ForEach(Array(how.enumerated()), id: \.offset) { index, words in
                    VStack(alignment: .leading, spacing: 12) { number(index + 1); Text(words).font(.words(16)).fixedSize(horizontal: false, vertical: true) }
                        .frame(maxHeight: .infinity, alignment: .top)
                        .card()
                        .accessibilityElement(children: .combine)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            // They look like something to press, so pressing one starts.
            .contentShape(Rectangle())
            .onTapGesture { flow.step = .what }
        } actions: {
            Link("Privacy", destination: Shop.privacy).buttonStyle(.plain).foregroundStyle(Color.brand).font(.words(14, .footnote)).padding(.trailing, 16)
            Button("Book a visit") { flow.step = .what }.buttonStyle(Big()).keyboardShortcut(.defaultAction)
        }
    }

    private func number(_ number: Int) -> some View {
        Text("\(number)")
            .font(.head(24, .title2))
            .foregroundStyle(.white)
            .frame(width: 44, height: 44)
            .background(Color.brand, in: Circle())
    }

    private var phone: some View {
        Screen {
            Title(text: "Garage door broken?", under: "We fix it, day or night.\nLangley and the Lower Mainland.")
            VStack(alignment: .leading, spacing: 16) {
                Text("How booking works").font(.head(26, .title2)).foregroundStyle(Color.deep).accessibilityAddTraits(.isHeader)
                ForEach(Array(how.enumerated()), id: \.offset) { index, words in
                    HStack(spacing: 16) {
                        number(index + 1)
                        Text(words).fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .card()
            Link("Privacy", destination: Shop.privacy)
                .buttonStyle(.plain)
                .foregroundStyle(Color.brand)
                .font(.words(14, .footnote))
                .frame(maxWidth: .infinity, minHeight: 44)
        } actions: {
            Button("Book a visit") { flow.step = .what }.buttonStyle(Big())
            Link(destination: Shop.tel) { Label("Call us \(Shop.phoneText)", systemImage: "phone.fill") }
                .buttonStyle(Big(quiet: true))
        }
    }
}

// MARK: - 1. What

struct WhatScreen: View {
    @EnvironmentObject private var flow: Flow

    var body: some View {
        Screen {
            Title(text: "What is wrong?", under: Shop.onMac ? "Pick one." : "Tap one.")
            // Close together, so all eight fit on one screen. A Mac has room for two side by side.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: Shop.onMac ? 2 : 1), spacing: Shop.onMac ? 12 : 8) {
                ForEach(Problem.all) { problem in
                    Button {
                        flow.problem = problem
                        flow.step = .who
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: problem.symbol)
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(Color.brand)
                                .frame(width: 32)
                                .accessibilityHidden(true)
                            Text(problem.words).font(.strong(Shop.onMac ? 16 : 18)).multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                            Image(systemName: flow.problem == problem ? "checkmark" : "chevron.right")
                                .foregroundStyle(Color.brand)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: Shop.onMac ? 44 : 32)
                        .card()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - 2. Who

struct WhoScreen: View {
    @EnvironmentObject private var flow: Flow
    @AppStorage("book.name") private var name = ""
    @AppStorage("book.phone") private var phone = ""
    @State private var tried = false
    @FocusState private var focus: Field?

    private enum Field { case name, phone, note }

    var body: some View {
        Screen {
            Title(text: "Who do we call?")
            if Shop.onMac {
                HStack(alignment: .top, spacing: 16) { nameField; phoneField }
            } else {
                nameField
                phoneField
            }
            field("Anything else? (you can skip this)", .note) {
                TextField("", text: $flow.note, axis: .vertical).lineLimit(3...6)
            }
        } actions: {
            Button("Next", action: next).buttonStyle(Big()).keyboardShortcut(.defaultAction)
        }
        // On a Mac, start typing straight away. A phone would cover half the screen with its keyboard.
        .task {
            guard Shop.onMac, !Booking.nameOK(name) else { return }
            try? await Task.sleep(nanoseconds: 300_000_000)
            focus = .name
        }
    }

    private var nameField: some View {
        field("Your name", .name, error: tried && !Booking.nameOK(name) ? "Type your name" : nil) {
            TextField("", text: $name)
                .textContentType(.name)
                .submitLabel(.next)
                .onSubmit { focus = .phone }
        }
    }

    private var phoneField: some View {
        field("Your phone number", .phone, error: tried && !Booking.phoneOK(phone) ? "Type a number we can call" : nil) {
            TextField("", text: $phone)
                .textContentType(.telephoneNumber)
                .keyboardType(.phonePad)
                .onSubmit(next)
        }
    }

    private func next() {
        tried = true
        if !Booking.nameOK(name) { focus = .name }
        else if !Booking.phoneOK(phone) { focus = .phone }
        else {
            focus = nil
            flow.step = .check
            return
        }
        UIAccessibility.post(notification: .announcement, argument: "Type your name and a phone number")
    }

    private func field<Content: View>(_ label: String, _ target: Field, error: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.strong(17)).accessibilityHidden(true)
            content()
                .textFieldStyle(.plain)
                .focused($focus, equals: target)
                .accessibilityLabel(label)
                .font(.words(Shop.onMac ? 17 : 20))
                .padding(Shop.onMac ? 12 : 16)
                .frame(minHeight: Shop.onMac ? 48 : 64)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(error != nil ? Color.alert : focus == target ? Color.brand : Color.black.opacity(0.16), lineWidth: 2)
                }
                // The whole box focuses the field, not only the line of text in it.
                .contentShape(Rectangle())
                .onTapGesture { focus = target }
            if let error { Text(error).font(.strong(17)).foregroundStyle(Color.alert) }
        }
    }
}

// MARK: - 3. Check and send

struct CheckScreen: View {
    @EnvironmentObject private var flow: Flow
    @AppStorage("book.name") private var name = ""
    @AppStorage("book.phone") private var phone = ""
    @State private var sending = false
    @State private var failed = false

    var body: some View {
        Screen {
            Title(text: "Check, then send", under: Shop.onMac ? "Wrong? Press Back." : "Wrong? Tap Back.")
            VStack(alignment: .leading, spacing: 16) {
                row("Problem", flow.problem?.words ?? "")
                row("Name", name)
                row("Phone", phone)
                if !flow.note.isEmpty { row("Note", flow.note) }
            }
            .card()
            if failed {
                Text("That did not send. Please call \(Shop.phoneText).")
                    .font(.strong(19))
                    .foregroundStyle(Color.alert)
            }
        } actions: {
            Button(action: send) {
                if sending { ProgressView().tint(.white) } else { Text(failed ? "Try again" : "Send") }
            }
            .buttonStyle(Big())
            .keyboardShortcut(.defaultAction)
            .disabled(sending)
            // The walk-through checks this before it presses send.
            .accessibilityIdentifier(Booking.isDryRun ? "send-dry" : "send")
            if failed {
                Link(destination: Shop.tel) { Label("Call \(Shop.phoneText)", systemImage: "phone.fill") }
                    .buttonStyle(Big(quiet: true))
            }
        }
        #if DEBUG
        .onReceive(NotificationCenter.default.publisher(for: .qaSend)) { _ in if Booking.isDryRun { send() } }
        #endif
    }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.words(16))
            Text(value).font(.strong(20))
        }
        .accessibilityElement(children: .combine)
    }

    private func send() {
        guard !sending, let problem = flow.problem, Booking.nameOK(name), Booking.phoneOK(phone) else {
            // Something went missing on the way here: go back to where it is asked.
            if !sending { flow.step = flow.problem == nil ? .what : .who }
            return
        }
        sending = true
        failed = false
        let body = Booking.body(name: name, phone: phone, problem: problem, note: flow.note)
        Task {
            do {
                try await Booking.send(body)
                // Only move on if they are still here, not if they tapped Back while it went.
                if flow.step == .check { flow.step = .done }
            } catch {
                failed = true
                UIAccessibility.post(notification: .announcement, argument: "That did not send. Please call \(Shop.phoneText)")
            }
            sending = false
        }
    }
}

// MARK: - Done

struct DoneScreen: View {
    @EnvironmentObject private var flow: Flow

    var body: some View {
        Screen {
            VStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(.largeTitle))
                    .imageScale(.large)
                    .scaleEffect(2)
                    .frame(height: 120)
                    .foregroundStyle(Color.brand)
                    .accessibilityHidden(true)
                Text("Sent. We will call you back.").font(.head(40)).foregroundStyle(Color.brand).accessibilityAddTraits(.isHeader)
                Text("Usually within 24 hours.\nIn a hurry? Call us now.")
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 32)
        } actions: {
            Link(destination: Shop.tel) { Label("Call \(Shop.phoneText)", systemImage: "phone.fill") }
                .buttonStyle(Big(quiet: true))
            Button("Done", action: flow.startOver).buttonStyle(Big()).keyboardShortcut(.defaultAction)
        }
    }
}
