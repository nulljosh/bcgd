import XCTest

// Books a visit the way a customer would and saves a picture of each screen to SHOTS.
// The app runs with -dryRun, so the booking it sends never reaches the shop.
final class Tour: XCTestCase {
    let app = XCUIApplication()
    let out = ProcessInfo.processInfo.environment["SHOTS"] ?? "/tmp/bestchoice-shots"
    var n = 0

    func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1.0)
        n += 1
        try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: String(format: "%@/%02d-%@.png", out, n, name)))
    }
    func check(_ ok: Bool, _ name: String) { print("QA \(ok ? "PASS" : "FAIL"): \(name)"); XCTAssertTrue(ok, name) }
    // Text inside a row or a card is part of that element's label, so look at everything.
    func text(_ has: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", has)).firstMatch }
    func see(_ has: String) { check(text(has).waitForExistence(timeout: 8), "shows \"\(has)\"") }
    func button(_ has: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS %@", has)).firstMatch }
    func tap(_ e: XCUIElement, _ name: String) {
        guard e.waitForExistence(timeout: 8) else { check(false, "find \(name)"); return }
        var tries = 0
        while !e.isHittable && tries < 6 { app.swipeUp(); tries += 1 }
        e.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    func testTour() {
        continueAfterFailure = true
        // A debug build with -dryRun starts with an empty form and sends nothing.
        app.launchArguments = ["-dryRun", "YES"]
        app.launch()

        see("Garage door broken?"); see("How booking works"); shot("start")
        check(app.links.matching(NSPredicate(format: "label CONTAINS %@", "(604) 240-0180")).firstMatch.exists, "the call button carries the number")

        tap(button("Book a visit"), "Book a visit"); see("What is wrong?"); shot("what")
        tap(button("Broken spring or cable"), "the spring problem"); see("Who do we call?")

        tap(app.buttons["Next"], "Next with nothing typed"); see("Type your name"); shot("who-errors")
        let name = app.textFields["Your name"]; tap(name, "name"); name.typeText("Sam Carter")
        let phone = app.textFields["Your phone number"]; tap(phone, "phone"); phone.typeText("6045550142")
        shot("who")
        tap(app.buttons["Next"], "Next"); see("Check, then send"); see("Broken spring or cable"); shot("check")

        // Never press send unless the app itself says nothing will reach the shop.
        guard app.buttons["send-dry"].waitForExistence(timeout: 8) else { check(false, "this build would send a real booking"); return }
        tap(app.buttons["send-dry"], "Send"); see("We will call you back"); shot("done")
        tap(app.buttons["Done"].firstMatch, "Done"); see("Garage door broken?")
    }
}
