import XCTest

@MainActor
extension NativeDesignReviewTests {
    func testActiveSetMotion() {
        continueAfterFailure = false
        setReduceMotion(false)
        reviewSetMotion()
    }

    func testActiveSetMotionWithReduceMotion() {
        continueAfterFailure = false
        restoresReduceMotion = true
        setReduceMotion(true)
        reviewSetMotion()
    }

    private func reviewSetMotion() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["ONLYBODY_DESIGN_REVIEW"] = "1"
        app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
        // Keep animations enabled in the gallery, including the normal-motion review.
        app.launchEnvironment["ONLYBODY_REDUCED_MATERIALS"] = "0"
        app.launch()
        defer { app.terminate() }
        XCTAssertTrue(app.buttons["designReview.next"].waitForExistence(timeout: 10))
        for index in 0..<7 { advance(app, from: index) }
        let add = app.buttons["active.set.add"]
        let actions = SetSwipeActions(app: app)
        for index in [2, 1] { actions.remove(index) }
        actions.swipe(0, fully: true)
        XCTAssertTrue(app.textFields["active.set.0.reps"].exists)
        XCTAssertFalse(app.buttons["active.set.0.delete"].exists)
        for _ in 0..<2 { add.tap(); actions.remove(1, fully: true) }
        for index in 1...8 {
            add.tap()
            XCTAssertTrue(add.isHittable)
            XCTAssertTrue(app.textFields["active.set.\(index).reps"].isHittable)
        }
        app.buttons["active.set.8.done"].tap()
        for _ in 0..<6 where !app.buttons["active.set.8.done"].isHittable { app.swipeUp() }
        actions.swipe(8, fully: true)
        XCTAssertTrue(app.textFields["active.set.8.reps"].exists)
        app.buttons["active.set.8.done"].tap()
        for index in (1...8).reversed() { actions.remove(index, fully: index.isMultiple(of: 2)) }
        XCTAssertTrue(app.textFields["active.set.0.reps"].exists)
        XCTAssertTrue(add.isHittable)
    }

    func setReduceMotion(_ enabled: Bool) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        defer { settings.terminate() }
        let toggle = settings.switches["Reduce Motion"]
        if !toggle.exists {
            let accessibility = settings.staticTexts["Accessibility"].firstMatch
            for _ in 0..<8 where !accessibility.isHittable { settings.swipeUp() }
            XCTAssertTrue(accessibility.isHittable)
            accessibility.tap()
            settings.staticTexts["Motion"].tap()
        }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        if (toggle.value as? String == "1") != enabled {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        let expected = NSPredicate(format: "value == %@", enabled ? "1" : "0")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: expected, object: toggle)], timeout: 5), .completed)
    }
}
