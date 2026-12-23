import XCTest

/// Verifies the exercise share control on movement detail screens.
@MainActor
final class ExerciseShareTests: XCTestCase {
    func testMovementDetailShowsShareButton() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
        app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
        app.launchEnvironment["ONLYBODY_DEMONSTRATION_FIXTURE"] = "ready"
        app.launchEnvironment["ONLYBODY_NOTIFICATION_FIXTURE"] = "authorized"
        app.launch()
        defer {
            if (testRun?.failureCount ?? 0) > 0 {
                let attachment = XCTAttachment(screenshot: app.screenshot())
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            app.terminate()
        }

        let library = app.tabBars.buttons["Exercises"]
        XCTAssertTrue(library.waitForExistence(timeout: 10))
        library.tap()

        let exerciseRow = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "library.exercise.")).firstMatch
        XCTAssertTrue(exerciseRow.waitForExistence(timeout: 10))
        exerciseRow.tap()

        let shareButton = app.buttons["movement.share"]
        XCTAssertTrue(shareButton.waitForExistence(timeout: 10))
        XCTAssertGreaterThanOrEqual(shareButton.frame.width + 0.5, 44)
        XCTAssertGreaterThanOrEqual(shareButton.frame.height + 0.5, 44)
    }
}
