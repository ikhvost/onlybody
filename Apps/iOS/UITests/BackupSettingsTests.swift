import XCTest

@MainActor
final class BackupSettingsTests: XCTestCase {
    func testDataSectionControlsEmptyHistoryAlertAndBackupShareSheet() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
        app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
        app.launch()
        defer { app.terminate() }

        tap(app.buttons["train.settings"])

        let exportBackup = app.buttons["settings.data.exportBackup"]
        let importBackup = app.buttons["settings.data.importBackup"]
        let exportCSV = app.buttons["settings.data.exportCSV"]

        scrollTo(exportCSV, in: app)
        assertHitArea(exportBackup, minimum: 44)
        assertHitArea(importBackup, minimum: 44)
        assertHitArea(exportCSV, minimum: 44)

        exportCSV.tap()
        let emptyAlert = app.alerts["Error"]
        XCTAssertTrue(emptyAlert.waitForExistence(timeout: 5))
        XCTAssertTrue(emptyAlert.staticTexts["There are no completed workouts in history yet."].exists)
        emptyAlert.buttons["OK"].tap()
        XCTAssertTrue(emptyAlert.waitForNonExistence(timeout: 5))

        exportBackup.tap()
        let shareSheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 10))
        XCTAssertTrue(app.cells["Save to Files"].waitForExistence(timeout: 5))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(shareSheet.waitForNonExistence(timeout: 5))
        XCTAssertTrue(exportBackup.waitForExistence(timeout: 5))
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.exists || !element.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(element.waitForExistence(timeout: 5), element.identifier)
    }

    private func assertHitArea(_ button: XCUIElement, minimum: CGFloat) {
        XCTAssertTrue(button.exists, button.identifier)
        XCTAssertGreaterThanOrEqual(button.frame.width + 0.5, minimum, button.identifier)
        XCTAssertGreaterThanOrEqual(button.frame.height + 0.5, minimum, button.identifier)
    }

    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), element.description)
        element.tap()
    }
}
