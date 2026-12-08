import XCTest

/// Captures actual screens with fictional history in a fresh, isolated store per language.
@MainActor
final class StoreScreenshotTests: XCTestCase {
    func testWebsiteScreenshots() {
        continueAfterFailure = false
        captureScenario(language: "en", locale: "en_US", workout: "Upper Body")
    }

    func testPopulatedScreenshots() {
        continueAfterFailure = false
        let languages = [
            ("en", "en_US", "Upper Body"),
            ("uk", "uk_UA", "Верх тіла"),
            ("pl", "pl_PL", "Góra ciała"),
            ("de", "de_DE", "Oberkörper"),
            ("fr", "fr_FR", "Haut du corps"),
            ("es", "es_ES", "Tren superior"),
            ("ja", "ja_JP", "上半身"),
            ("pt-BR", "pt_BR", "Superiores"),
            ("zh-Hant", "zh_Hant_TW", "上肢訓練"),
            ("sv", "sv_SE", "Överkropp"),
            ("nl", "nl_NL", "Bovenlichaam")
        ]
        for (language, locale, workout) in languages {
            captureScenario(language: language, locale: locale, workout: workout)
        }
    }

    private func captureScenario(language: String, locale: String, workout: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launchEnvironment["ONLYBODY_UI_FIXTURE"] = "catalog"
        app.launchEnvironment["ONLYBODY_UI_STORE"] = UUID().uuidString
        app.launchEnvironment["ONLYBODY_DEMONSTRATION_FIXTURE"] = "ready"
        app.launchEnvironment["ONLYBODY_NOTIFICATION_FIXTURE"] = "authorized"
        app.launchEnvironment["ONLYBODY_SCREENSHOT_FIXTURE"] = "populated"
        app.launchEnvironment["ONLYBODY_SCREENSHOT_LANGUAGE"] = language
        app.launchEnvironment["ONLYBODY_SCREENSHOT_ELAPSED_SECONDS"] = "1638"
        XCUIDevice.shared.orientation = .portrait
        XCUIDevice.shared.press(.home)
        app.launch()
        defer { app.terminate() }

        let isWeights = JourneyProduct.name == "OnlyWeights"

        // 1. Train screen (OnlyBody 01 / OnlyWeights 03)
        XCTAssertTrue(app.buttons["workout.start.\(workout)"].waitForExistence(timeout: 10))
        capture(isWeights ? "03-train" : "01-train", language: language)

        // 2. Training Log (OnlyWeights 01 / OnlyBody 03) — captured before saving today's workout
        tapTab(.log, language: language, in: app)
        XCTAssertTrue(app.buttons["session.row"].firstMatch.waitForExistence(timeout: 10))
        capture(isWeights ? "01-training-log" : "03-training-log", language: language)

        // 3. Workout Builder (04-workout-builder)
        tapTab(.train, language: language, in: app)
        tap("workout.edit.\(workout)", in: app)
        let save = app.buttons["builder.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(save.frame.width, save.frame.height, "Save must retain its intrinsic horizontal size")
        capture("04-workout-builder", language: language)
        tap("builder.back", in: app)

        // 4. Active Workout + Rest Timer (02-active-rest) & clean Active Workout (08-active-workout)
        tap("workout.start.\(workout)", in: app)
        tap("active.start", in: app)
        tap("active.set.0.done", in: app)
        XCTAssertTrue(app.staticTexts["rest.remaining"].waitForExistence(timeout: 10))
        capture("02-active-rest", language: language)
        tap("rest.skip", in: app)
        XCTAssertTrue(app.staticTexts["rest.remaining"].waitForNonExistence(timeout: 5))
        capture("08-active-workout", language: language)

        // 5. Complete all 4 exercises × 3 sets and capture Completion screen (05-completion)
        tap("active.set.1.done", in: app)
        tap("active.set.2.done", in: app)
        for exerciseIndex in 1...3 {
            if app.buttons["active.exercise.\(exerciseIndex)"].exists {
                tap("active.exercise.\(exerciseIndex)", in: app)
            }
            for setIndex in 0..<3 {
                tap("active.set.\(setIndex).done", in: app)
            }
        }
        tap("active.end", in: app)
        let endSaveTitles = [
            "en": "End & Save", "uk": "Завершити й зберегти", "pl": "Zakończ i zapisz",
            "de": "Beenden und speichern", "fr": "Terminer et enregistrer", "es": "Terminar y guardar",
            "ja": "終了して保存", "pt-BR": "Encerrar e salvar", "zh-Hant": "結束並儲存",
            "sv": "Avsluta och spara", "nl": "Beëindigen en opslaan"
        ]
        let endSave = app.alerts.buttons[endSaveTitles[language] ?? "End & Save"]
        XCTAssertTrue(endSave.waitForExistence(timeout: 10))
        endSave.tap()

        XCTAssertTrue(app.staticTexts["completion.status"].waitForExistence(timeout: 10))
        let closeButton = app.buttons["active.close"]
        XCTAssertTrue(closeButton.waitForExistence(timeout: 10))
        let savedPredicate = NSPredicate(format: "isEnabled == true")
        expectation(for: savedPredicate, evaluatedWith: closeButton)
        waitForExpectations(timeout: 10)
        XCTAssertTrue(app.descendants(matching: .any)["completion.muscles.diagram"].firstMatch.waitForExistence(timeout: 5))
        capture("05-completion", language: language)
        closeButton.tap()
        XCTAssertTrue(app.buttons["workout.start.\(workout)"].waitForExistence(timeout: 10))

        // 6. Exercise Library (06-exercise-library)
        tapTab(.library, language: language, in: app)
        let search = app.textFields["library.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        capture("06-exercise-library", language: language)

        // 7. Exercise Guide with offline technique cues + muscle map (07-exercise-guide)
        let guideExercise = isWeights ? JourneyProduct.libraryExercise : JourneyProduct.exercise
        search.tap()
        search.typeText(guideExercise)
        tap("library.exercise.\(guideExercise)", in: app)
        XCTAssertFalse(app.buttons["demonstration.openYouTube"].exists)
        XCTAssertEqual(app.webViews.count, 0, "Screenshots must not enable third-party connections")
        let diagram = app.descendants(matching: .any)["movement.muscleDiagram"]
        XCTAssertTrue(diagram.waitForExistence(timeout: 10))
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
        start.press(forDuration: 0.05, thenDragTo: end)
        capture("07-exercise-guide", language: language)
        tap("movement.back", in: app)
        tapTab(.train, language: language, in: app)
    }

    private enum StoreTab {
        case train, log, library

        var identifier: String {
            switch self {
            case .train: "tab.train"
            case .log: "tab.log"
            case .library: "tab.library"
            }
        }

        func title(for language: String) -> String {
            switch self {
            case .train:
                let titles = [
                    "en": "Train", "uk": "Тренування", "pl": "Trening", "de": "Training",
                    "fr": "Entraînement", "es": "Entrenar", "ja": "トレーニング", "pt-BR": "Treinar",
                    "zh-Hant": "訓練", "sv": "Träning", "nl": "Trainen"
                ]
                return titles[language] ?? "Train"
            case .log:
                let titles = [
                    "en": "Log", "uk": "Журнал", "pl": "Dziennik", "de": "Protokoll",
                    "fr": "Journal", "es": "Registro", "ja": "履歴", "pt-BR": "Histórico",
                    "zh-Hant": "紀錄", "sv": "Logg", "nl": "Logboek"
                ]
                return titles[language] ?? "Log"
            case .library:
                let titles = [
                    "en": "Exercises", "uk": "Вправи", "pl": "Ćwiczenia", "de": "Übungen",
                    "fr": "Exercices", "es": "Ejercicios", "ja": "種目", "pt-BR": "Exercícios",
                    "zh-Hant": "動作庫", "sv": "Övningar", "nl": "Oefeningen"
                ]
                return titles[language] ?? "Exercises"
            }
        }
    }

    private func tapTab(_ tab: StoreTab, language: String, in app: XCUIApplication) {
        let titled = app.tabBars.buttons[tab.title(for: language)]
        if titled.waitForExistence(timeout: 5) {
            titled.tap()
            return
        }
        let fallback = app.tabBars.buttons[tab.identifier]
        XCTAssertTrue(fallback.waitForExistence(timeout: 5), "Missing tab: \(tab.identifier)")
        fallback.tap()
    }

    private func tap(_ identifier: String, in app: XCUIApplication) {
        let button = app.buttons[identifier]
        XCTAssertTrue(button.exists || button.waitForExistence(timeout: 10), "Missing button: \(identifier)")
        for _ in 0..<6 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func capture(_ name: String, language: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        let prefix = language == "en" ? JourneyProduct.name : "\(JourneyProduct.name)-\(language)"
        attachment.name = "\(prefix)-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
