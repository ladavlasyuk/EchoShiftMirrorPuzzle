import XCTest

final class FieldFlowTests: XCTestCase {
    let app = XCUIApplication()
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app.launchEnvironment["ECHO_TEST_SESSION"] = UUID().uuidString
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }
    func tap(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[title].firstMatch
        XCTAssertTrue(button.exists || button.waitForExistence(timeout: 12), title, file: file, line: line)
        button.tap()
    }
    func shot(_ name: String) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.6))
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    private func assertPortrait(_ window: XCUIElement) {
        let portrait = NSPredicate { _, _ in window.frame.height > window.frame.width }
        let rotated = XCTNSPredicateExpectation(predicate: portrait, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [rotated], timeout: 10), .completed)
    }

    func testPrivacyPolicy() {
        let button = app.buttons["Privacy Policy"]
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        XCTAssertTrue(button.isHittable)
        button.tap()
        XCTAssertTrue(app.webViews.descendants(matching: .any)["https://gtappinfo.top/a-vdm-30/privacy-policy/"].firstMatch.waitForExistence(timeout: 90))
        let window = app.windows.firstMatch
        let portraitSize = window.frame.size
        for direction: UIDeviceOrientation in [.portrait, .landscapeLeft, .landscapeRight] {
            XCUIDevice.shared.orientation = direction
            let size = direction.isLandscape
                ? CGSize(width: portraitSize.height, height: portraitSize.width) : portraitSize
            let bounds = CGRect(origin: .zero, size: size)
            let fillsScreen = NSPredicate { _, _ in
                let frame = self.app.webViews.firstMatch.frame
                return abs(frame.minX - bounds.minX) <= 1 && abs(frame.minY - bounds.minY) <= 1
                    && abs(frame.maxX - bounds.maxX) <= 1 && abs(frame.maxY - bounds.maxY) <= 1
            }
            let settled = XCTNSPredicateExpectation(predicate: fillsScreen, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 10), .completed)
        }
        tap("Done")
        assertPortrait(window)
        XCTAssertTrue(button.isHittable)
        tap("Enter campaign")
        XCUIDevice.shared.orientation = .landscapeLeft
        assertPortrait(window)
    }

    func testStartupBrowserFailureReturnsToGame() {
        app.terminate()
        app.launchEnvironment["ECHO_TEST_ENTRY"] = "mock#https://127.0.0.1:58497/"
        app.launch()
        XCTAssertTrue(app.buttons["Retry"].waitForExistence(timeout: 90))
        XCUIDevice.shared.orientation = .landscapeLeft
        let window = app.windows.firstMatch
        XCTAssertGreaterThan(window.frame.width, window.frame.height)
        tap("Open game")
        assertPortrait(window)
        XCTAssertTrue(app.buttons["Privacy Policy"].waitForExistence(timeout: 5))
    }

    func testPortraitGalleryAndGameFlow() {
        XCTAssertTrue(app.buttons["Enter campaign"].waitForExistence(timeout: 12))
        shot("01-mission-control")
        tap("Chapters")
        tap("Chapter 1, Awakening")
        XCTAssertTrue(app.buttons["Field 1, First Light"].exists)
        tap("Back")
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 4))
        shot("02-chapter-atlas")
        tap("Home")
        tap("Enter campaign")
        tap("Move right")
        tap("Undo")
        tap("Hint")
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Move '")).firstMatch.waitForExistence(
                timeout: 8))
        tap("Move right")
        shot("03-first-light")
        tap("Pause")
        tap("Resume field")
        tap("Move right")
        tap("Move up")
        XCTAssertTrue(app.staticTexts["IN SYNC"].waitForExistence(timeout: 5))
        shot("04-in-sync")
        tap("Leave field")
        tap("Endless")
        XCTAssertTrue(app.buttons["Generate field"].waitForExistence(timeout: 8))
        shot("05-endless")
        tap("Generate field")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 30))
        shot("06-drift-field")
        tap("Pause")
        tap("Leave field")
        tap("Back")
        tap("Level editor")
        tap("Create field")
        tap("Cell 1, 1, Floor")
        tap("Cell 2, 1, Floor")
        tap("Cell 3, 4, Floor")
        shot("07-level-editor")
        tap("Save")
        XCTAssertTrue(app.staticTexts["MY FIELDS"].waitForExistence(timeout: 10))
        tap("Back")
        tap("Back")
        tap("Profile")
        XCTAssertTrue(app.staticTexts["PLAYER PROFILE"].waitForExistence(timeout: 5))
        shot("08-player-profile")
        XCTAssertTrue(app.staticTexts["First Light"].exists)
    }
    func testWorkshopPlaytestAndProfileEditing() {
        tap("Level editor")
        tap("Create field")
        tap("Test")
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 8))
        tap("Move right")
        tap("Move right")
        tap("Move right")
        tap("Move up")
        XCTAssertTrue(app.staticTexts["IN SYNC"].waitForExistence(timeout: 5))
        tap("Return to workshop")
        tap("Save")
        XCTAssertTrue(app.staticTexts["MY FIELDS"].waitForExistence(timeout: 5))
        tap("Back")
        tap("Back")
        tap("Profile")
        tap("Edit profile")
        let name = app.textFields["Player"]
        name.tap()
        name.typeText(" Vega\n")
        tap("Save profile")
        XCTAssertTrue(app.staticTexts["Player Vega"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        tap("Profile")
        XCTAssertTrue(app.staticTexts["Player Vega"].waitForExistence(timeout: 10))
    }
    func testInteractiveTutorialAndSettingsPersistence() {
        tap("Settings")
        tap("Flight school")
        tap("Practice right")
        tap("Practice right")
        tap("Practice up")
        XCTAssertTrue(app.staticTexts["IN SYNC"].exists)
        tap("Back")
        tap("Swipes")
        app.terminate()
        app.launch()
        tap("Enter campaign")
        XCTAssertFalse(app.buttons["Move right"].exists)
        XCTAssertTrue(app.staticTexts["SWIPE A FIELD TO MOVE"].exists)
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.36))
        start.press(forDuration: 0.06, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.68, dy: 0.36)))
        XCTAssertTrue(app.buttons["Undo"].isEnabled)
        tap("Undo")
        XCTAssertFalse(app.buttons["Undo"].isEnabled)
    }
}
