import XCTest

/// Latin-script canonical and translated search smoke check.
/// Ukrainian tab labels, in-place switching, and translated search are covered in `LanguageSettingsTests`.
@MainActor
final class LocalizationSmokeTests: XCTestCase {
    func testSupportedLanguages() {
        continueAfterFailure = false
        let language = "pl"
        let locale = "pl_PL"
        let exercisesTabTitle = "Ćwiczenia"
        let trainTabTitle = "Trening"
        #if ONLYWEIGHTS
        let name = "Odwrotne rozpiętki z hantlami"
        let canonicalName = "Dumbbell Reverse Fly"
        #else
        let name = "Utrzymanie pozycji hollow body"
        let canonicalName = "Hollow Body Hold"
        #endif
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
        app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
        app.launchEnvironment["ONLYBODY_DEMONSTRATION_FIXTURE"] = "ready"
        app.launchEnvironment["ONLYBODY_NOTIFICATION_FIXTURE"] = "authorized"
        app.launch()
        defer {
            if (testRun?.failureCount ?? 0) > 0 { capture("\(language)-failure") }
            app.terminate()
        }
        tapTab(title: exercisesTabTitle, fallbackIdentifier: "tab.library", in: app)
        let search = app.textFields["library.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        search.typeText(canonicalName)
        let row = app.buttons["library.exercise.\(canonicalName)"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Canonical search failed: \(language)")
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: canonicalName.count))
        search.typeText(name)
        XCTAssertEqual(search.value as? String, name, "The keyboard must enter the full localized query")
        search.typeText("\n")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"),
                                                                    object: app.keyboards.firstMatch)], timeout: 5), .completed)
        for _ in 0..<5 where !row.exists || !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Translated search failed: \(language), input: \(search.value ?? "nil")\n\(app.debugDescription)")
        row.tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 10))
        XCTAssertEqual(app.webViews.count, 0)
        tap("movement.back", in: app)
        tapTab(title: trainTabTitle, fallbackIdentifier: "tab.train", in: app)
        tap("train.settings", in: app)
        XCTAssertTrue(app.buttons["settings.back"].waitForExistence(timeout: 5))
    }

    private func tapTab(title: String, fallbackIdentifier: String, in app: XCUIApplication) {
        let titled = app.tabBars.buttons[title]
        if titled.waitForExistence(timeout: 5) {
            titled.tap()
            return
        }
        let fallback = app.tabBars.buttons[fallbackIdentifier]
        XCTAssertTrue(fallback.waitForExistence(timeout: 5), "Missing tab \(title) / \(fallbackIdentifier)")
        fallback.tap()
    }

    private func tap(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.exists || button.waitForExistence(timeout: 10))
        button.tap()
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "\(JourneyProduct.name)-localization-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
