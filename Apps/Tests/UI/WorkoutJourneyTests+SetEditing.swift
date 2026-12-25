import XCTest

@MainActor
extension WorkoutJourneyTests {
    func testActiveSetEditingPreservesHistoryAndTemplate() {
        launchWorkout(sets: 3)
        tap("workout.start.E2E Workout")
        tap("active.start")
        let actions = SetSwipeActions(app: app)
        XCTAssertFalse(app.buttons["active.set.removeLast"].exists)
        setValue("8", field: "reps", index: 2)
        setValue("10", field: "weight", index: 2)
        dismissKeyboardOutside(app.textFields["active.set.2.weight"])
        tap("active.set.2.done")
        actions.swipe(2, fully: true) // Completed sets cannot be removed.
        XCTAssertTrue(app.textFields["active.set.2.reps"].exists)
        XCTAssertFalse(app.buttons["active.set.2.delete"].exists)
        actions.swipe(1)
        XCTAssertTrue(app.buttons["active.set.1.delete"].waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(app.buttons["active.set.1.delete"].frame.width, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["active.set.1.delete"].frame.height, 44)
        tap("active.set.1.delete")
        waitForRemovedSet(2)
        XCTAssertEqual(app.textFields["active.set.1.reps"].value as? String, "8")
        XCTAssertEqual(app.textFields["active.set.1.weight"].value as? String, "10")
        tap("active.set.add")
        XCTAssertEqual(app.textFields["active.set.2.reps"].value as? String, "8")
        actions.remove(2, fully: true)
        waitForRemovedSet(2)
        actions.remove(0, fully: true)
        waitForRemovedSet(1)
        XCTAssertTrue(app.buttons["active.set.add"].isHittable)
        XCTAssertEqual(app.textFields["active.set.0.reps"].value as? String, "8")
        tap("active.set.add")
        tap("active.set.1.done")
        tap("active.end")
        tap("End & Save")
        tap("active.close")
        verifyHistory(reps: 16, firstSetReps: 8)
        app.terminate()
        app.launch()
        tap("workout.edit.E2E Workout")
        XCTAssertTrue(app.staticTexts["Sets: 3 · Reps: 12 · Rest: 45 sec"].waitForExistence(timeout: 10))
    }

    func testSetSwipeClosingPreservesNavigationAndKeyboardEditing() {
        launchWorkout(sets: 3, includesSecondExercise: true)
        tap("workout.start.E2E Workout")
        tap("active.start")
        let actions = SetSwipeActions(app: app)
        setValue("9", field: "reps", index: 0)
        actions.swipe(0)
        XCTAssertTrue(app.buttons["active.set.0.delete"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        actions.swipe(1)
        XCTAssertTrue(app.buttons["active.set.1.delete"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["active.set.0.delete"].waitForNonExistence(timeout: 3))
        tap("active.set.add")
        XCTAssertTrue(app.buttons["active.set.1.delete"].waitForNonExistence(timeout: 3))
        XCTAssertEqual(app.textFields["active.set.0.reps"].value as? String, "9")
        actions.swipe(0)
        app.swipeUp()
        XCTAssertTrue(app.buttons["active.set.0.delete"].waitForNonExistence(timeout: 3))
        // The edge gesture still navigates; swipes starting inside a row do not.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        XCTAssertTrue(app.buttons["active.exercise.0"].waitForExistence(timeout: 3))
    }

    func waitForRemovedSet(_ index: Int) {
        XCTAssertTrue(app.textFields["active.set.\(index).reps"].waitForNonExistence(timeout: 3))
    }
}
