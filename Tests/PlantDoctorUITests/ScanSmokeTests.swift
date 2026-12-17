import XCTest

/// Walks through the main flow once: pick a sample leaf, analyze it, see a result, start again.
final class ScanSmokeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSampleLeafShowsAResult() {
        let app = XCUIApplication()
        // Launch arguments override saved settings, so the test always starts in the same state.
        app.launchArguments = ["-hasSeenOnboarding", "YES", "-appLanguage", "en"]
        app.launch()

        let sample = app.buttons["sample_leaf_1"]
        XCTAssertTrue(sample.waitForExistence(timeout: 10))
        for _ in 0..<3 where !sample.isHittable { app.swipeUp() }
        sample.tap()

        let analyze = app.buttons["analyze"]
        XCTAssertTrue(analyze.waitForExistence(timeout: 5))
        analyze.tap()

        XCTAssertTrue(app.staticTexts["resultTitle"].waitForExistence(timeout: 10))

        let again = app.buttons["scanAgain"]
        for _ in 0..<5 where !(again.exists && again.isHittable) { app.swipeUp() }
        again.tap()
        XCTAssertTrue(app.buttons["takePhoto"].waitForExistence(timeout: 5))
    }
}
