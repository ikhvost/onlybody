import XCTest

@MainActor
extension WorkoutJourneyTests {
    func testActiveExerciseAddAndRemovePreservesTemplate() {
        launchWorkout(sets: 1)
        tap("workout.start.E2E Workout")
        tap("active.start")
        tap("active.list")

        swipeExerciseCard(0)
        XCTAssertFalse(app.buttons["active.exercise.0.remove"].exists)

        let addExercise = app.buttons["active.exercise.add"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 10))
        XCTAssertGreaterThanOrEqual(addExercise.frame.width + 0.5, 44)
        XCTAssertGreaterThanOrEqual(addExercise.frame.height + 0.5, 52)
        addExercise.tap()

        pickExerciseInActiveSheet(JourneyProduct.libraryExercise)

        let secondExercise = app.buttons["active.exercise.1"]
        XCTAssertTrue(secondExercise.waitForExistence(timeout: 10))
        XCTAssertTrue(secondExercise.label.contains(JourneyProduct.libraryExercise))

        tap("active.exercise.0")
        tap("active.set.0.done")
        tap("active.list")

        swipeExerciseCard(0)
        XCTAssertFalse(app.buttons["active.exercise.0.remove"].exists)

        swipeExerciseCard(1)
        let secondRemove = app.buttons["active.exercise.1.remove"]
        XCTAssertTrue(secondRemove.waitForExistence(timeout: 3))
        XCTAssertGreaterThanOrEqual(secondRemove.frame.width + 0.5, 44)
        XCTAssertGreaterThanOrEqual(secondRemove.frame.height + 0.5, 44)
        secondRemove.tap()
        tap("Cancel")
        XCTAssertTrue(secondExercise.exists)

        swipeExerciseCard(1)
        XCTAssertTrue(secondRemove.waitForExistence(timeout: 3))
        secondRemove.tap()
        tap("Remove exercise")
        XCTAssertTrue(secondExercise.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["active.resume"].isEnabled)

        tap("active.exercise.add")
        pickExerciseInActiveSheet(JourneyProduct.libraryExercise)
        XCTAssertTrue(app.buttons["active.resume"].isEnabled)

        tap("active.resume")
        tap("active.set.0.done")
        tap("active.end")
        tap("End & Save")
        tap("active.close")

        tap("tab.log")
        let row = app.buttons["session.row"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let firstLoggedExercise = app.buttons["session.exercise.0"]
        XCTAssertTrue(firstLoggedExercise.waitForExistence(timeout: 10))
        XCTAssertEqual(firstLoggedExercise.label, JourneyProduct.exercise)
        let secondLoggedExercise = app.buttons["session.exercise.1"]
        XCTAssertTrue(secondLoggedExercise.exists)
        XCTAssertEqual(secondLoggedExercise.label, JourneyProduct.libraryExercise)

        tap("Back to log")
        XCTAssertTrue(app.buttons["session.row"].waitForExistence(timeout: 10))
        tap("tab.train")
        tap("workout.edit.E2E Workout")
        let savedRows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "builder.movement."))
        XCTAssertEqual(savedRows.count, 1)
    }

    private func swipeExerciseCard(_ index: Int) {
        let card = app.otherElements["active.exercise.\(index).card"]
        XCTAssertTrue(card.waitForExistence(timeout: 3))
        for _ in 0..<6 where !card.isHittable { app.swipeUp() }
        XCTAssertTrue(card.isHittable)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: card.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: 0.5)))
    }

    private func pickExerciseInActiveSheet(_ name: String) {
        let search = app.textFields["exercisePicker.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText(name)
        tap("exercise.pick.\(name)")
    }
}
