import XCTest

/// Walks the main journeys in demo mode, so nothing reaches the shared database.
/// Set the simulator's location to Boston Common first (42.3554, -71.0640).
final class PeePalUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-PeePalDemo"]
    }

    private func open(_ more: [String] = []) {
        app.launchArguments += more
        app.launch()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        if allow.waitForExistence(timeout: 1) { allow.tap() }
        XCTAssertTrue(app.buttons["Walk"].waitForExistence(timeout: 20), "The best pick shows once the location is known")
    }

    private func row(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func text(containing part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", part)).firstMatch
    }

    private func search(_ words: String) {
        let field = app.textFields.firstMatch
        field.press()
        field.typeText(words + "\n")
    }

    private func signIn() {
        let email = app.textFields["Email"]
        XCTAssertTrue(email.waitForExistence(timeout: 5))
        email.press()
        email.typeText("demo@example.com\n")
        app.secureTextFields["Password"].typeText("demo1234\n") // Return moves on, then signs in
    }

    /// Saves a picture when SNAP_DIR is set
    private func snap(_ name: String) {
        guard let folder = ProcessInfo.processInfo.environment["SNAP_DIR"] else { return }
        Thread.sleep(forTimeInterval: 1.2)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
    }

    private func openStation() {
        search("South Station")
        XCTAssertTrue(row("South Station").waitForExistence(timeout: 5))
        row("South Station").press()
        XCTAssertTrue(app.buttons["Walk there"].waitForExistence(timeout: 5))
        app.buttons["Sheet Grabber"].swipeUp()
    }

    func testFindAndFilter() {
        open()
        snap("home")
        app.buttons["No passcode"].press()
        XCTAssertFalse(row("South Station").exists, "Places with a passcode are filtered out")
        app.buttons["No passcode"].press()
        search("zzz")
        XCTAssertTrue(app.staticTexts["No restrooms match"].waitForExistence(timeout: 5))
        app.buttons["Clear search and filters"].press()
        XCTAssertTrue(app.buttons["Walk"].waitForExistence(timeout: 5))
        openStation()
        snap("detail")
    }

    func testRatingNeedsAnAccountAndIsReallySaved() {
        open()
        openStation()
        app.buttons["Rate it"].press()
        XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 5))
        snap("signin")
        signIn()
        XCTAssertTrue(app.buttons["4  Good"].waitForExistence(timeout: 5), "Goes on to the rating after signing in")
        XCTAssertFalse(app.buttons["Save rating"].isEnabled)
        app.buttons["4  Good"].press()
        snap("rate")
        app.buttons["Save rating"].press()
        XCTAssertTrue(app.staticTexts["Thanks, your rating is saved."].waitForExistence(timeout: 5))
        snap("saved")
        app.buttons["Done"].press()
        XCTAssertTrue(app.staticTexts["from 3 ratings"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Rated 3.0 out of 5"].firstMatch.exists)

        // Rating again replaces the first one
        app.buttons["Rate it"].press()
        app.buttons["5  Great facilities"].press()
        app.buttons["Save rating"].press()
        app.buttons["Done"].press()
        XCTAssertTrue(app.descendants(matching: .any)["Rated 3.3 out of 5"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["from 3 ratings"].exists)
    }

    func testSigningInKeepsAPlaceTheDatabaseNamesDifferently() {
        open()
        search("Copley Place")
        row("Copley Place").press()
        app.buttons["Sheet Grabber"].swipeUp()
        app.buttons["Rate it"].press()
        signIn()
        XCTAssertTrue(app.buttons["4  Good"].waitForExistence(timeout: 5), "Still the same place after signing in")
        XCTAssertTrue(app.staticTexts["Copley Place Mall"].exists)
    }

    func testReportShowsAWarning() {
        open()
        openStation()
        app.buttons["Report a problem"].press()
        signIn()
        app.buttons["Permanently closed"].press()
        app.buttons["Send report"].press()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        app.buttons["Done"].press()
        XCTAssertTrue(text(containing: "permanently closed").waitForExistence(timeout: 5))
    }

    func testAddWithoutKnowingALatitude() {
        open()
        app.buttons["Add a restroom"].press()
        signIn()
        let name = app.textFields["Name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        let address = app.textFields["Address"]
        let filled = NSPredicate { _, _ in (address.value as? String)?.contains("MA") == true }
        wait(for: [expectation(for: filled, evaluatedWith: nil)], timeout: 15)
        snap("add")
        name.press()
        name.typeText("Test kiosk\n")
        app.buttons["Add restroom"].press()
        XCTAssertTrue(app.staticTexts["Thanks, it's on the map."].waitForExistence(timeout: 5))
        app.buttons["Done"].press()
        search("Test kiosk")
        XCTAssertTrue(row("Test kiosk").waitForExistence(timeout: 5))

        app.buttons["Sheet Grabber"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)))
        app.buttons["Profile"].press()
        XCTAssertTrue(app.buttons["Restrooms I added"].waitForExistence(timeout: 5))
        snap("profile")
        app.buttons["Restrooms I added"].press()
        row("Test kiosk").press()
        XCTAssertTrue(app.buttons["Walk there"].waitForExistence(timeout: 5), "Opens the place on the map")
    }

    func testLargestText() {
        open(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        snap("large-home")
        app.buttons["Sheet Grabber"].swipeUp()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Best pick'")).firstMatch.press()
        XCTAssertTrue(app.buttons["Walk there"].waitForExistence(timeout: 5))
        snap("large-detail")
    }
}

private extension XCUIElement {
    /// Taps the middle of the element. XCUITest can't work out a hit point for a sheet on top of a sheet.
    func press(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(waitForExistence(timeout: 6), "\(self) is not on screen", file: file, line: line)
        // Let sheets and the keyboard finish moving first
        var last = CGRect.null
        for _ in 0..<12 where frame != last {
            last = frame
            Thread.sleep(forTimeInterval: 0.35)
        }
        coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }
}
