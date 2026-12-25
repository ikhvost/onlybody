import XCTest

/// Verifies editing/deleting saved sessions in Log and opening exercise progress from Log and Library.
@MainActor
final class LogSessionEditingTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        await MainActor.run {
            continueAfterFailure = false
            app = XCUIApplication()
            app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
            app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
            app.launchEnvironment["ONLYBODY_DEMONSTRATION_FIXTURE"] = "ready"
            app.launchEnvironment["ONLYBODY_NOTIFICATION_FIXTURE"] = "authorized"
            app.launchEnvironment["ONLYBODY_UI_WORKOUT_EXERCISES"] = JourneyProduct.exercise
            app.launchEnvironment["ONLYBODY_UI_WORKOUT_SETS"] = "1"
            app.launchEnvironment["ONLYBODY_UI_WORKOUT_REST"] = "45"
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

    func testEditDeleteAndExerciseProgressJourneys() {
        app.launch()
        let start = app.buttons["workout.start.E2E Workout"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()

        tapButton("active.start")
        tapButton("active.set.0.done")
        tapButton("active.end")
        tapButton("End & Save")
        tapButton("active.close")

        let logTab = app.tabBars.buttons["Log"]
        XCTAssertTrue(logTab.waitForExistence(timeout: 10))
        logTab.tap()

        XCTAssertTrue(app.descendants(matching: .any)["log.muscleVolume"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["log.muscleVolume.diagram"].waitForExistence(timeout: 10))
        tapButton("log.muscleVolume.period.30")
        tapButton("log.muscleVolume.mode.freshness")
        XCTAssertTrue(app.descendants(matching: .any)["log.muscleVolume.diagram"].waitForExistence(timeout: 10))
        tapButton("log.muscleVolume.period.7")

        tapButton("session.row")
        XCTAssertTrue(app.staticTexts["session.duration"].waitForExistence(timeout: 10))

        tapButton("session.edit")
        replaceText(in: "sessionEditor.minutes", with: "5")
        replaceText(in: "sessionEditor.seconds", with: "10")
        replaceText(in: "sessionEditor.reps.0.0", with: "15abc")
        XCTAssertEqual(app.textFields["sessionEditor.reps.0.0"].value as? String, "15")
        tapButton("sessionEditor.save")

        let updatedDuration = app.staticTexts["session.duration"]
        XCTAssertTrue(updatedDuration.waitForExistence(timeout: 10))
        XCTAssertEqual(updatedDuration.label, "5:10")
        XCTAssertEqual(app.staticTexts["session.total.0"].label, "Total reps: 15")

        tapButton("session.exercise.0")
        XCTAssertTrue(app.staticTexts["exerciseHistory.name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["exerciseHistory.name"].label, JourneyProduct.exercise)
        XCTAssertTrue(app.descendants(matching: .any)["exerciseHistory.records"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["exerciseHistory.set.0"].label.contains("Reps: 15"))
        tapButton("exerciseHistory.back")

        tapButton("session.delete")
        let confirmDelete = app.alerts.buttons["Delete session"]
        XCTAssertTrue(confirmDelete.waitForExistence(timeout: 5))
        confirmDelete.tap()

        XCTAssertTrue(app.descendants(matching: .any)["log.activity"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.descendants(matching: .any)["log.muscleVolume"].exists)
        XCTAssertEqual(app.buttons.matching(identifier: "session.row").count, 0)

        let libraryTab = app.tabBars.buttons["Exercises"]
        XCTAssertTrue(libraryTab.waitForExistence(timeout: 10))
        libraryTab.tap()

        let search = app.textFields["library.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText(JourneyProduct.libraryExercise)

        tapButton("library.exercise.\(JourneyProduct.libraryExercise)")
        tapButton("movement.history")
        XCTAssertTrue(app.staticTexts["exerciseHistory.name"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["exerciseHistory.name"].label, JourneyProduct.libraryExercise)
        XCTAssertTrue(app.staticTexts["exerciseHistory.empty"].waitForExistence(timeout: 10))
        tapButton("exerciseHistory.back")
        XCTAssertTrue(app.buttons["movement.back"].waitForExistence(timeout: 10))
    }

    private func tapButton(_ identifier: String) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(identifier)\n\(app.debugDescription)")
        button.tap()
    }

    private func replaceText(in identifier: String, with value: String) {
        let field = app.textFields[identifier]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "\(identifier)\n\(app.debugDescription)")
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        let clear = String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4)
        field.typeText(clear + value)
    }
}
