import XCTest

extension WorkoutJourneyTests {
    func testActiveWorkoutSurvivesBackgroundAndRelaunch() {
        launchWorkout(sets: 3, restSeconds: 90)
        tap("workout.start.E2E Workout")
        tap("active.start")
        setValue("8", field: "reps", index: 0)
        tap("active.set.0.done")
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["rest.skip"].waitForExistence(timeout: 10))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["active.set.0.done"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.textFields["active.set.0.reps"].value as? String, "8")
        XCTAssertTrue(app.buttons["rest.skip"].exists)
        tap("rest.skip")
        tap("active.end")
        tap("End & Save")
        tap("active.close")
        app.terminate()
        app.launch()
        verifyHistory(reps: 8)
    }
}
