import XCTest

@MainActor
extension WorkoutJourneyTests {
    func testChangingExerciseResetsSetScrollPosition() {
        launchWorkout(includesSecondExercise: true)
        tap("workout.start.E2E Workout")
        tap("active.start")
        setValue("15", field: "reps", index: 0)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        let add = app.buttons["active.set.add"]
        for _ in 0..<6 where !add.isHittable { app.swipeUp() }
        add.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertEqual(app.textFields["active.set.1.reps"].value as? String, "15")
        for _ in 0..<6 { add.tap() }
        XCTAssertTrue(app.textFields["active.set.7.reps"].isHittable)
        setValue("9", field: "reps", index: 7)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        SetSwipeActions(app: app).remove(7, fully: true)
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        waitForRemovedSet(7)
        tap("active.list")
        tap("active.exercise.1")
        // The exercise actions at the top must be visible without scrolling back up.
        XCTAssertTrue(app.buttons["active.guide"].isHittable)
        XCTAssertTrue(app.textFields["active.set.0.reps"].isHittable)
        tap("active.list")
        tap("active.exercise.0")
        XCTAssertTrue(app.buttons["active.guide"].isHittable)
        XCTAssertTrue(app.textFields["active.set.0.reps"].isHittable)
    }
}
