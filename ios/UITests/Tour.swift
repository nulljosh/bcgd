import XCTest

// Walks every screen, checks the things a customer would do, and saves a picture of each to SHOTS.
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
    func text(_ has: String) -> XCUIElement { app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", has)).firstMatch }
    func see(_ has: String) { check(text(has).waitForExistence(timeout: 8), "shows \"\(has)\"") }
    // SwiftUI shows a Link as a link and a Button as a button; a customer does not care which.
    func button(_ has: String) -> XCUIElement {
        let p = NSPredicate(format: "label CONTAINS[c] %@", has)
        let buttons = app.buttons.matching(p), links = app.links.matching(p)
        let deadline = Date().addingTimeInterval(8)
        while Date() < deadline && !buttons.firstMatch.exists && !links.firstMatch.exists { Thread.sleep(forTimeInterval: 0.3) }
        let all = buttons.allElementsBoundByIndex + links.allElementsBoundByIndex
        return all.first { $0.isHittable } ?? all.first ?? buttons.firstMatch
    }
    func tap(_ e: XCUIElement, _ name: String) {
        guard e.waitForExistence(timeout: 8) else { check(false, "find \(name)"); return }
        var tries = 0
        while !e.isHittable && tries < 8 { app.swipeUp(velocity: 900); tries += 1 }
        e.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }
    func tab(_ name: String) { tap(app.tabBars.buttons[name], "\(name) tab") }
    func back() { tap(app.navigationBars.buttons.element(boundBy: 0), "Back") }

    func testTour() {
        continueAfterFailure = true
        app.launchArguments = ["-dryRun", "YES", "-book.name", "", "-book.phone", "", "-book.email", ""]
        app.launch()

        // Home, top to bottom
        see("Expert Garage Door Company"); shot("home")
        check(button("Call anytime (604) 240-0180").exists, "call button carries the number")
        for part in ["home-services", "home-process", "home-why", "home-jobs", "home-reviews", "home-areas"] {
            app.swipeUp(velocity: 1100); shot(part)
        }
        see("Areas We Serve")
        tap(button("Langley"), "Langley pill"); see("Garage Door Repair in Langley"); shot("area")
        back()

        // Services: search by symptom, open one, read his page
        tab("Services"); see("Emergency Repair"); shot("services")
        let search = app.searchFields.firstMatch
        tap(search, "search"); search.typeText("crooked")
        see("Door hangs crooked"); shot("services-search")
        tap(button("Garage Door Repair"), "the repair result")
        see("Signs you need this"); shot("service")
        tap(button("Read more about"), "read more")
        check(app.webViews.firstMatch.waitForExistence(timeout: 10), "his page opens"); shot("service-page")
        back(); back()
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }

        // Book: empty form complains, a filled one sends
        tab("Book"); see("Book a Service"); shot("book")
        tap(button("Request booking"), "send empty")
        see("Add your name"); shot("book-errors")
        app.swipeDown()
        let name = app.textFields["Name"]; tap(name, "Name"); name.typeText("Sam Carter")
        let phone = app.textFields["Phone"]; tap(phone, "Phone"); phone.typeText("6045550142")
        tap(app.buttons["Done"], "keyboard Done")
        tap(app.buttons["Service"], "service menu")
        tap(app.buttons["Springs"], "Springs"); shot("book-filled")
        tap(button("Request booking"), "send")
        see("Thank You"); shot("book-thanks")

        // Tips: the list and one post
        tab("Tips"); check(app.buttons.count > 3, "posts listed"); shot("tips")
        tap(app.scrollViews.buttons.firstMatch, "first post")
        check(app.webViews.firstMatch.waitForExistence(timeout: 10), "post opens"); shot("post")
        app.webViews.firstMatch.swipeUp(); shot("post-body")
        back()

        // Contact: the request just sent, questions, reviews
        tab("Contact"); see("Contact Us"); shot("contact")
        see("Your Requests")
        app.swipeUp(velocity: 900); shot("contact-areas")
        tap(button("What do you fix?"), "first question"); see("Springs, cables, rollers"); shot("contact-faq")
        tap(button("Reviews"), "Reviews"); see("Trusted Across"); shot("reviews")
    }
}
