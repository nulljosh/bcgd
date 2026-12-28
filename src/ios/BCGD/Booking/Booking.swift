import Foundation

enum Booking {
    static func nameOK(_ name: String) -> Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func phoneOK(_ phone: String) -> Bool {
        let clean = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.filter(\.isNumber).count >= 7 && clean.count <= 30
    }

    /// The same row the website's form sends. The customer's own words go in the message.
    static func body(name: String, phone: String, problem: Problem, note: String) -> [String: Any] {
        #if targetEnvironment(macCatalyst)
        let from = "Sent from the Mac app"
        #else
        let from = "Sent from the iPhone app"
        #endif
        let message = [problem.words, note.trimmingCharacters(in: .whitespacesAndNewlines), from].filter { !$0.isEmpty }.joined(separator: "\n")
        // The API refuses a name over 100 characters and a message over 2000.
        return ["name": String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100)),
                "phone": phone.trimmingCharacters(in: .whitespacesAndNewlines),
                "service": problem.service,
                "message": String(message.prefix(1900)),
                "status": "Lead"]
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
