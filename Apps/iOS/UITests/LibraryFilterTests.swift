import XCTest

/// Catalog filtering is independent of workout creation and navigation journeys.
@MainActor
final class LibraryFilterTests: XCTestCase {
    func testCancelReopenAndApplyEquipment() {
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
        tap("catalog.filters", in: app)
        tap("filter.Chest", in: app)
        tap("filters.close", in: app)
        XCTAssertEqual(app.buttons["catalog.filters"].value as? String, "0")
        tap("catalog.filters", in: app)
        let equipment = app.buttons["equipment.\(JourneyProduct.libraryEquipment)"]
        XCTAssertTrue(equipment.waitForExistence(timeout: 5))
        revealEquipment(equipment, in: app)
        equipment.tap()
        XCTAssertTrue(equipment.isSelected)
        XCTAssertTrue(app.buttons["filters.done"].exists)
        tap("filters.done", in: app)
        XCTAssertEqual(app.buttons["catalog.filters"].value as? String, "1")
        tap("catalog.filters", in: app)
        XCTAssertTrue(app.buttons["equipment.\(JourneyProduct.libraryEquipment)"].isSelected)
        XCTAssertFalse(app.buttons["filter.Chest"].isSelected)
        tap("equipment.all", in: app)
        tap("filters.done", in: app)
        XCTAssertEqual(app.buttons["catalog.filters"].value as? String, "0")
    }

    private func revealEquipment(_ button: XCUIElement, in app: XCUIApplication) {
        let done = app.buttons["filters.done"]
        // Existence and isHittable alone allow partially obscured chips. Keep the
        // entire chip clear of the fixed footer, including its surrounding padding.
        for _ in 0..<4 {
            if button.isHittable && button.frame.maxY < done.frame.minY - done.frame.height {
                return
            }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTFail("Equipment remains obscured by the filter footer: \(button.identifier)")
    }

    private func tap(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\(identifier)\n\(app.debugDescription)")
        button.tap()
    }
}
