import XCTest

@MainActor
final class LanguageSettingsTests: XCTestCase {
    func testLanguageChangesInPlacePersistsAndCanFollowTheSystemAgain() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
        app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
        app.launch()
        defer { app.terminate() }

        tap(app.tabBars.buttons["Exercises"])
        XCTAssertTrue(app.textFields["library.search"].waitForExistence(timeout: 10))
        tap(app.tabBars.buttons["Train"])
        tap(app.buttons["train.settings"])

        let language = app.buttons["settings.language"]
        XCTAssertTrue(language.waitForExistence(timeout: 5))
        XCTAssertEqual(language.value as? String, "System default")
        let translations = [("English", "Settings"), ("Polski", "Ustawienia"), ("Deutsch", "Einstellungen"),
                            ("Français", "Réglages"), ("Українська", "Налаштування")]
        for (name, settingsTitle) in translations {
            tap(language)
            tap(app.buttons[name])
            XCTAssertTrue(app.staticTexts[settingsTitle].waitForExistence(timeout: 5), name)
            XCTAssertEqual(language.value as? String, name)
        }

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertEqual(language.label, "Мова")
        tap(app.buttons["settings.back"])
        XCTAssertTrue(app.tabBars.buttons["Журнал"].exists)
        tap(app.tabBars.buttons["Вправи"])
        verifyUkrainianExerciseSearch(in: app)

        app.terminate()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Вправи"].waitForExistence(timeout: 10))
        tap(app.buttons["train.settings"])
        XCTAssertTrue(language.waitForExistence(timeout: 5))
        XCTAssertEqual(language.value as? String, "Українська")
        tap(language)
        tap(app.buttons["Як у системі"])
        XCTAssertTrue(app.staticTexts["Settings"].waitForExistence(timeout: 5))
        XCTAssertEqual(language.value as? String, "System default")
        tap(app.buttons["settings.back"])
        XCTAssertTrue(app.tabBars.buttons["Exercises"].waitForExistence(timeout: 5))

        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Exercices"].waitForExistence(timeout: 10))
    }

    private func verifyUkrainianExerciseSearch(in app: XCUIApplication) {
        #if ONLYWEIGHTS
        let query = "гантелей у нахилі"
        let name = "Розведення гантелей у нахилі"
        let key = "Dumbbell Reverse Fly"
        #else
        let query = "човника"
        let name = "Утримання «човника» на спині"
        let key = "Hollow Body Hold"
        #endif
        let field = app.textFields["library.search"]
        tap(field)
        field.typeText(query)
        XCTAssertEqual(field.value as? String, query)
        field.typeText("\n")
        let row = app.buttons["library.exercise.\(key)"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains(name), row.label)
    }

    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), element.description)
        element.tap()
    }
}
