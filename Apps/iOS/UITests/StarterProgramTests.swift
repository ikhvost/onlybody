import XCTest

/// Verifies one-tap starter programs on the empty Train screen create editable persisted workouts.
@MainActor
final class StarterProgramTests: XCTestCase {
    private(set) var app: XCUIApplication!

    override func setUp() async throws {
        await MainActor.run {
            continueAfterFailure = false
            app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
            app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
            app.launchEnvironment["ONLYBODY_DEMONSTRATION_FIXTURE"] = "ready"
            app.launchEnvironment["ONLYBODY_NOTIFICATION_FIXTURE"] = "authorized"
        }
    }

    override func tearDown() async throws {
        await MainActor.run {
            if (testRun?.failureCount ?? 0) > 0 {
                let screenshot = XCTAttachment(screenshot: app.screenshot())
                screenshot.lifetime = .keepAlways
                add(screenshot)
            }
            app.terminate()
        }
    }

    func testOneTapStarterProgramCreatesEditableWorkoutsThatSurviveRelaunch() {
        app.launch()

        let upperLower = app.buttons["starter.program.upper-lower"]
        XCTAssertTrue(upperLower.waitForExistence(timeout: 10))
        XCTAssertGreaterThanOrEqual(upperLower.frame.height, 44)

        let customCreate = app.buttons["workout.create.empty"]
        for _ in 0..<4 where !customCreate.isHittable { app.swipeUp() }
        XCTAssertTrue(customCreate.waitForExistence(timeout: 5))
        XCTAssertGreaterThanOrEqual(customCreate.frame.height, 44)

        for _ in 0..<4 where !upperLower.isHittable { app.swipeDown() }
        upperLower.tap()

        XCTAssertTrue(app.buttons["workout.start.Upper Body"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["workout.edit.Upper Body"].exists)
        XCTAssertTrue(app.buttons["workout.start.Lower Body"].exists)
        XCTAssertTrue(app.buttons["workout.edit.Lower Body"].exists)
        XCTAssertFalse(upperLower.exists)

        app.buttons["workout.edit.Upper Body"].tap()
        let nameField = app.textFields["builder.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 10))
        XCTAssertEqual(nameField.value as? String, "Upper Body")
        XCTAssertGreaterThan(
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "builder.movement.")).count,
            0
        )

        app.buttons["builder.back"].tap()
        XCTAssertTrue(app.buttons["workout.start.Upper Body"].waitForExistence(timeout: 10))

        app.terminate()
        app.launch()

        XCTAssertTrue(app.buttons["workout.start.Upper Body"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["workout.start.Lower Body"].exists)
    }
}
