import XCTest

extension WorkoutJourneyTests {
    func testCompletionScreenInteractionsAndSharePreview() {
        launchWorkout(sets: 2)
        tap("workout.start.E2E Workout")
        tap("active.start")
        tap("active.set.0.done")
        tap("rest.skip")
        tap("active.end")
        tap("End & Save")

        XCTAssertTrue(app.staticTexts["completion.status"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["completion.sets"].exists)
        XCTAssertFalse(app.buttons["completion.tab.activity"].exists)

        let diagram = app.descendants(matching: .any)["completion.muscles.diagram"].firstMatch
        for _ in 0..<4 where !diagram.exists { app.swipeUp() }
        XCTAssertTrue(diagram.exists)

        let exerciseRow = app.buttons["completion.exercise.0"]
        for _ in 0..<6 where !exerciseRow.isHittable { app.swipeUp() }
        tap("completion.exercise.0")
        XCTAssertTrue(app.staticTexts["Set 1 · Reps: 12"].waitForExistence(timeout: 5))

        tap("completion.share")
        XCTAssertTrue(app.descendants(matching: .any)["completion.share.preview"].waitForExistence(timeout: 5))
        tap("completion.share.style.stats")
        tap("completion.share.close")

        tap("active.close")
        XCTAssertTrue(app.buttons["tab.train"].waitForExistence(timeout: 10))
    }
}
