#if DEBUG
import SwiftUI

extension Notification.Name {
    static let qaSend = Notification.Name("qaSend")
}

/// For screenshots and tests: -dryRun YES starts clean and sends nothing, -qaStep who opens on a step.
enum QA {
    static func reset() {
        guard UserDefaults.standard.bool(forKey: "dryRun") else { return }
        for key in ["book.name", "book.phone"] { UserDefaults.standard.removeObject(forKey: key) }
    }

    static var step: Flow.Step? { UserDefaults.standard.string(forKey: "qaStep").flatMap(Flow.Step.init(rawValue:)) }
}

/// `-dryRun YES -bookTour YES`: the app books a made-up visit by itself, to be filmed.
/// It refuses to run unless nothing can reach the shop.
enum BookingTour {
    @MainActor static func run(_ flow: Flow) async {
        guard UserDefaults.standard.bool(forKey: "bookTour"), Booking.isDryRun else { return }
        func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

        await wait(4)
        flow.step = .what
        await wait(3)
        flow.problem = Problem.all[1]
        flow.step = .who
        await wait(2)
        for (key, value) in [("book.name", "Sam Carter"), ("book.phone", "604 555 0142")] {
            for length in 1...value.count {
                UserDefaults.standard.set(String(value.prefix(length)), forKey: key)
                await wait(0.1)
            }
            await wait(0.8)
        }
        flow.step = .check
        await wait(4)
        NotificationCenter.default.post(name: .qaSend, object: nil)
        await wait(5)
        flow.startOver()
    }
}
#endif
