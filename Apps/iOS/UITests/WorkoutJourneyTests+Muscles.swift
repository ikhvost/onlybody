import XCTest

extension WorkoutJourneyTests {
    func testActiveMusclesOpenSeparatelyAndPreserveSession() {
        launchWorkout(sets: 3, restSeconds: 90)
        tap("workout.start.E2E Workout")
        XCTAssertFalse(app.descendants(matching: .any)["active.muscles.summary.diagram"].exists)
        tap("active.muscles")
        let diagram = app.descendants(matching: .any)["active.muscles.summary.diagram"].firstMatch
        XCTAssertTrue(diagram.waitForExistence(timeout: 5))
        XCTAssertTrue(diagram.label.contains("More primary sets"))
        let description = diagram.label
        tap("active.muscles.close")
        tap("active.start")
        tap("active.set.0.done")
        tap("active.list")
        let restBefore = app.staticTexts["rest.remaining"].label
        tap("active.muscles")
        XCTAssertTrue(diagram.waitForExistence(timeout: 5))
        XCTAssertEqual(diagram.label, description)
        tap("active.muscles.close")
        XCTAssertTrue(app.staticTexts["rest.remaining"].exists)
        XCTAssertNotEqual(app.staticTexts["rest.remaining"].label, restBefore)
        tap("active.resume")
        XCTAssertEqual(app.buttons["active.set.0.done"].value as? String, "Completed")
        XCTAssertTrue(app.buttons["active.set.1.done"].exists)
    }

    func testSmartRerollUpdatesDraftAndSurvivesRelaunch() {
        launchApp()
        tap("workout.create")
        tap("creation.smart")
        tap("smart.target.Full Body")
        tap("smart.continue")
        tap("smart.preview")
        let reroll = app.buttons["smart.reroll"]
        XCTAssertTrue(reroll.waitForExistence(timeout: 10))
        XCTAssertEqual(reroll.label, "Refresh workout")
        XCTAssertGreaterThanOrEqual(reroll.frame.height, 44)
        let movements = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "builder.movement."))
        let before = movements.allElementsBoundByIndex.map(\.label)
        XCTAssertFalse(before.isEmpty)
        tap("smart.reroll")
        let changed = NSPredicate { [self] _, _ in
            app.buttons["smart.reroll"].isEnabled && movements.allElementsBoundByIndex.map(\.label) != before
        }
        expectation(for: changed, evaluatedWith: app)
        waitForExpectations(timeout: 20)
        XCTAssertFalse(app.alerts.firstMatch.exists)
        let after = movements.allElementsBoundByIndex.map(\.label)
        let diagram = app.descendants(matching: .any)["builder.muscles.diagram"].firstMatch
        for _ in 0..<8 where !diagram.isHittable { app.swipeUp() }
        XCTAssertTrue(diagram.isHittable)
        XCTAssertTrue(diagram.label.contains("More primary sets"))
        let description = diagram.label
        tap("builder.save")
        app.terminate()
        app.launch()
        tap("workout.overview.Smart Selection")
        XCTAssertTrue(reroll.waitForExistence(timeout: 10))
        XCTAssertEqual(movements.allElementsBoundByIndex.map(\.label), after)
        for _ in 0..<8 where !diagram.isHittable { app.swipeUp() }
        XCTAssertEqual(diagram.label, description)
    }
}
