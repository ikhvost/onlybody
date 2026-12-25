import XCTest

extension WorkoutJourneyTests {
    /// Launches once, after the scenario has selected its fixture and system adapters.
    func launchApp() {
        app.launch()
        let settings = app.buttons["train.settings"]
        XCTAssertTrue(settings.exists || settings.waitForExistence(timeout: 10))
    }

    /// Seeds only setup data. All edits, active sessions and history still use the shipping UI and repositories.
    func launchWorkout(sets: Int = 1, restSeconds: Int = 45, includesSecondExercise: Bool = false, demonstration: String = "ready") {
        var names = [JourneyProduct.exercise]
        if includesSecondExercise { names.append(JourneyProduct.libraryExercise) }
        app.launchEnvironment["ONLYBODY_UI_WORKOUT_EXERCISES"] = names.joined(separator: "\n")
        app.launchEnvironment["ONLYBODY_UI_WORKOUT_SETS"] = String(sets)
        app.launchEnvironment["ONLYBODY_UI_WORKOUT_REST"] = String(restSeconds)
        app.launchEnvironment["ONLYBODY_DEMONSTRATION_FIXTURE"] = demonstration
        launchApp()
        let start = app.buttons["workout.start.E2E Workout"]
        XCTAssertTrue(start.exists || start.waitForExistence(timeout: 10))
    }
}
