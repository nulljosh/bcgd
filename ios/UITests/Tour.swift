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
    // Text inside a row or a card is part of that element's label, so look at everything.
    func text(_ has: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", has)).firstMatch }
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
        // Scroll towards it: what we want can be above the screen as well as below.
        while !e.isHittable && tries < 10 {
            if e.frame.midY < app.frame.midY { app.swipeDown(velocity: 900) } else { app.swipeUp(velocity: 900) }
            tries += 1
        }
        e.tap()
        Thread.sleep(forTimeInterval: 0.6)
    }
    func tab(_ name: String) { tap(app.tabBars.buttons[name], "\(name) tab") }
    func back() { tap(app.navigationBars.buttons.element(boundBy: 0), "Back") }

    func testTour() {
        continueAfterFailure = true
        // A debug build with -dryRun starts with an empty form and sends nothing.
        app.launchArguments = ["-dryRun", "YES"]
        app.launch()

        // Home, top to bottom
        see("Expert Garage Door Company"); shot("home")
        check(button("Call anytime (604) 240-0180").exists, "call button carries the number")
        for part in 1...9 {
            app.swipeUp(velocity: 1100); shot("home-\(part)")
        }
        see("Areas We Serve")
        tap(app.buttons["Langley"], "Langley pill"); see("Garage Door Repair in Langley"); shot("area")
        back()

        // Services: search by symptom, open one, read his page
        tab("Services"); see("Garage Door Maintenance"); shot("services")
        let search = app.searchFields.firstMatch
        tap(search, "search"); search.typeText("crooked")
        see("Door hangs crooked"); shot("services-search")
        tap(button("Garage Door Repair"), "the repair result")
        see("Signs you need this"); shot("service")
        tap(button("Read more about"), "read more")
        check(app.webViews.staticTexts.firstMatch.waitForExistence(timeout: 30), "his page opens"); shot("service-page")
        back(); back()
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }

        // Book: empty form complains, a filled one sends
        tab("Book"); see("Book a Service"); shot("book")
        // Never press send unless the app itself says nothing will reach the shop.
        guard app.buttons["send-dry"].waitForExistence(timeout: 8) else { check(false, "this build would send a real booking"); return }
        tap(button("Request booking"), "send empty")
        see("Add your name"); shot("book-errors")
        app.swipeDown()
        let name = app.textFields["Name"]; tap(name, "Name"); name.typeText("Sam Carter")
        let phone = app.textFields["Phone"]; tap(phone, "Phone"); phone.typeText("6045550142")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() } // no on-screen keyboard, no Done
        tap(app.buttons["Springs"], "Springs"); shot("book-filled")
        tap(button("Request booking"), "send")
        see("Thank You"); shot("book-thanks")

        // Tips: the list and one post
        tab("Tips"); check(app.scrollViews.buttons.firstMatch.waitForExistence(timeout: 8) && app.scrollViews.buttons.count > 3, "posts listed"); shot("tips")
        tap(app.scrollViews.buttons.firstMatch, "first post")
        check(app.webViews.staticTexts.firstMatch.waitForExistence(timeout: 30), "post opens"); shot("post")
        app.webViews.firstMatch.swipeUp(); shot("post-body")
        back()

        // Contact: the request just sent, questions, reviews
        tab("Contact"); see("Contact Us"); shot("contact")
        see("Your Requests")
        app.swipeUp(velocity: 900); shot("contact-areas")
        tap(button("What do you fix?"), "first question"); see("Springs, cables, rollers"); shot("contact-faq")
        tap(button("Reviews"), "Reviews"); see("Trusted Across"); shot("reviews")
    }

    // A link inside one of his pages opens the matching screen.
    func testArticleLink() {
        app.launchArguments = ["-dryRun", "YES", "-qaOpen", "page:/services/"]
        app.launch()
        // The first web page on a cold simulator takes its time.
        let link = app.webViews.links["Garage Door Repair"].firstMatch
        check(link.waitForExistence(timeout: 40), "his services page shows its links")
        tap(link, "a link inside his services page")
        see("Signs you need this"); shot("article-link")
    }
}
