import SwiftUI

/// A booking someone sent from this phone. Kept on the phone only, so they can see what they asked for.
struct Request: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    var service: String
    var message: String

    private static let key = "requests"
    static func all() -> [Request] {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([Request].self, from: $0) } ?? []
    }
    static func add(_ r: Request) {
        if let data = try? JSONEncoder().encode([r] + all()) { UserDefaults.standard.set(data, forKey: key) }
    }
}

enum Booking {
    /// The same row the website's form sends. The table has no email column, so it rides in the message.
    static func body(name: String, phone: String, email: String, service: String, message: String) -> [String: Any] {
        let notes = [message, email.isEmpty ? "" : "Email: \(email)", "Sent from the iPhone app"].filter { !$0.isEmpty }
        // The API refuses a name over 100 characters and a message over 2000.
        return ["name": String(name.prefix(100)), "phone": phone, "service": service, "message": String(notes.joined(separator: "\n").prefix(1900)), "status": "Lead"]
    }

    /// Screenshots and tests must never put a made-up customer in the shop's list.
    static var isDryRun: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "dryRun")
        #else
        false
        #endif
    }

    static func send(_ body: [String: Any]) async throws {
        if isDryRun {
            try await Task.sleep(for: .milliseconds(400))
            return
        }
        var request = URLRequest(url: Shop.leads)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 20
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { throw URLError(.badServerResponse) }
    }
}

/// The website's booking form: name, phone, optional email, a service, what's wrong.
struct BookView: View {
    @EnvironmentObject private var router: Router
    @AppStorage("book.name") private var name = ""
    @AppStorage("book.phone") private var phone = ""
    @AppStorage("book.email") private var email = ""
    @State private var service = ""
    @State private var message = ""
    @State private var sending = false
    @State private var failed = false
    @State private var sent = false
    @State private var tried = false
    @FocusState private var focus: Field?
    @Environment(\.accessibilityReduceMotion) private var still

    private enum Field { case name, phone, email, message }

    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanPhone: String { phone.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var phoneOK: Bool { cleanPhone.filter(\.isNumber).count >= 7 && cleanPhone.count <= 30 }
    private var ready: Bool { !cleanName.isEmpty && phoneOK && !service.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PlanksBand {
                    VStack(alignment: .leading, spacing: 12) {
                        Heading(sent ? "Thank You" : "Book a Service", size: 36, color: .white)
                        Text(sent ? "Your request is with the shop." : "Call any time or send a request. We'll confirm a time.")
                            .font(.copyBold(17)).foregroundStyle(.white)
                    }
                }
                if sent { thanks } else { form }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.white)
        .navigationTitle("Book")
        .onAppear(perform: pick)
        .onChange(of: router.asked) { _ in sent = false; pick() }
        #if DEBUG
        // The filmed walk-through picks a service, then sends.
        .onReceive(NotificationCenter.default.publisher(for: .qaBook)) { note in
            if let choice = note.object as? String { service = choice } else if Booking.isDryRun { submit() }
        }
        #endif
    }

    private func pick() {
        guard let wanted = router.wanted else { return }
        if Site.home.options.contains(wanted) { service = wanted; sent = false }
        router.wanted = nil
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            field("Name", .name, error: tried && cleanName.isEmpty ? "Add your name" : nil) {
                TextField("", text: $name)
                    .textContentType(.name).submitLabel(.next)
                    .focused($focus, equals: .name).onSubmit { focus = .phone }
                    .accessibilityLabel("Name")
            }
            field("Phone", .phone, error: tried && !phoneOK ? (cleanPhone.count > 30 ? "Just the number, please" : "Add a number we can call") : nil) {
                TextField("", text: $phone)
                    .textContentType(.telephoneNumber).keyboardType(.phonePad)
                    .focused($focus, equals: .phone)
                    .accessibilityLabel("Phone")
            }
            field("Email (optional)", .email) {
                TextField("", text: $email)
                    .textContentType(.emailAddress).keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .focused($focus, equals: .email)
                    .accessibilityLabel("Email, optional")
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Service").font(.copyBold(14, relativeTo: .subheadline)).foregroundStyle(Color.deep)
                    .accessibilityAddTraits(.isHeader)
                Flow {
                    ForEach(Site.home.options, id: \.self) { option in
                        let picked = service == option
                        Button { service = option; focus = nil } label: {
                            Text(option)
                                .font(.copyBold(14, relativeTo: .subheadline))
                                .foregroundStyle(picked ? Color.white : Color.deep)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 44)
                                .background(picked ? Color.teal : Color.surface, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.teal, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(picked ? .isSelected : [])
                    }
                }
                if tried && service.isEmpty { problem("Pick the closest one") }
            }
            field("What's wrong with the door? (optional)", .message) {
                TextField("", text: $message, axis: .vertical)
                    .lineLimit(4...8)
                    .focused($focus, equals: .message)
                    .accessibilityLabel("What's wrong with the door, optional")
            }

            Button(action: submit) {
                if sending { ProgressView().tint(.white) } else { Text("Request booking") }
            }
            .buttonStyle(Capsule50(fill: .teal))
            .disabled(sending)
            // The walk-through checks this before it presses send.
            .accessibilityIdentifier(Booking.isDryRun ? "send-dry" : "send")
            .padding(.top, 4)

            if failed {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Could not send that. Please call \(Shop.phoneText) and we will book you right away.")
                        .font(.copyBold(15, relativeTo: .subheadline)).foregroundStyle(Color.alert)
                    Link(destination: Shop.tel) { Label("Call \(Shop.phoneText)", systemImage: "phone.fill") }
                        .buttonStyle(Capsule50(fill: .charcoal))
                }
                .accessibilityElement(children: .contain)
            }

            Link(destination: Shop.tel) {
                Text("Emergency? Call \(Shop.phoneText), open 24/7.").font(.copyBold(15, relativeTo: .subheadline)).underline().foregroundStyle(Color.teal)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    private func field<Content: View>(_ label: String, _ target: Field, error: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.copyBold(14, relativeTo: .subheadline)).foregroundStyle(Color.deep)
                .accessibilityHidden(true)
            content()
                .font(.copy())
                .foregroundStyle(Color.charcoal)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(minHeight: 50)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(error == nil ? Color.teal : Color.alert, lineWidth: 1))
                // The whole box focuses the field, not only the line of text in it.
                .contentShape(Rectangle())
                .onTapGesture { focus = target }
            if let error { problem(error) }
        }
    }

    private func problem(_ text: String) -> some View {
        Text(text).font(.copy(13, relativeTo: .footnote)).foregroundStyle(Color.alert)
    }

    /// VoiceOver hears what went wrong even when it is off screen.
    private func announce(_ text: String) {
        UIAccessibility.post(notification: .announcement, argument: text)
    }

    private func submit() {
        tried = true
        focus = nil
        guard ready, !sending else {
            if !sending {
                // Jumping to the first missing box also scrolls it into view.
                focus = cleanName.isEmpty ? .name : !phoneOK ? .phone : nil
                announce("Add your name, a phone number and a service")
            }
            return
        }
        sending = true
        failed = false
        let note = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = Booking.body(name: cleanName, phone: cleanPhone, email: email.trimmingCharacters(in: .whitespaces), service: service, message: note)
        Task {
            do {
                try await Booking.send(body)
                Request.add(Request(service: service, message: note))
                message = ""; tried = false
                withAnimation(still ? nil : .easeInOut(duration: 0.2)) { sent = true }
            } catch {
                failed = true
                announce("Could not send that. Please call \(Shop.phoneText)")
            }
            sending = false
        }
    }

    private var thanks: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                RoundIcon(symbol: "checkmark")
                // His own thank-you page.
                Text(Site.pages["/thank-you/"]?.body.plain ?? "We've received your message and will get back to you within the next 24 hours.")
                    .font(.copyBold()).foregroundStyle(Color.charcoal)
            }
            .siteCard()
            Link(destination: Shop.tel) { Label("Call anytime \(Shop.phoneText)", systemImage: "phone.fill") }
                .buttonStyle(Capsule50(fill: .charcoal))
            Button("Send another request") { withAnimation(still ? nil : .easeInOut(duration: 0.2)) { sent = false } }
                .buttonStyle(Capsule50(fill: .white, text: .teal, outline: .teal))
        }
        .padding(16)
    }
}
