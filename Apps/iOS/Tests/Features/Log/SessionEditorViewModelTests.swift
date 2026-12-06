import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SessionEditorViewModelTests {
    @Test func editsDurationAndRepsWithoutDriftingUntouchedWeightsInPounds() async {
        let preferences = WorkoutPreferences()
        preferences.weightUnit = .pounds
        let exactKg = 61.235
        let item = SessionItemSnapshot(order: 0, exerciseName: "Bench Press", setReps: [8, 8], weightKg: exactKg, setWeightsKg: [exactKg, exactKg])
        let session = SessionSnapshot(durationSeconds: 125, workoutName: "Upper", items: [item])
        let repository = MockSessionRepository()
        let editor = SessionEditorViewModel(
            session: session,
            sessions: repository,
            preferences: preferences,
            alwaysShowsWeight: true,
            numberLocale: Locale(identifier: "en_US")
        )

        #expect(!editor.hasChanges)
        #expect(!editor.canSave)

        editor.minutesText = "3"
        editor.secondsText = "15"
        editor.updateReps("10", itemID: item.id, setID: editor.items[0].sets[0].id)
        #expect(editor.hasChanges)
        #expect(editor.canSave)

        let saved = await editor.save()
        #expect(saved?.durationSeconds == 195)
        #expect(saved?.items.first?.setReps == [10, 8])
        #expect(saved?.items.first?.setWeightsKg == [exactKg, exactKg])
        #expect(repository.savedSessions.count == 1)
    }

    @Test func editsWeightAndUpgradesLegacyWeightOnlyWhenChanged() async {
        let preferences = WorkoutPreferences()
        let legacy = SessionItemSnapshot(order: 0, exerciseName: "Squats", setReps: [10, 10], weightKg: 40, setWeightsKg: nil)
        let session = SessionSnapshot(durationSeconds: 600, workoutName: "Legs", items: [legacy])
        let repository = MockSessionRepository()
        let editor = SessionEditorViewModel(
            session: session,
            sessions: repository,
            preferences: preferences,
            alwaysShowsWeight: true,
            numberLocale: Locale(identifier: "en_US")
        )

        editor.updateReps("12", itemID: legacy.id, setID: editor.items[0].sets[0].id)
        let savedUntouchedLegacy = await editor.save()
        #expect(savedUntouchedLegacy?.items[0].setWeightsKg == nil)
        #expect(savedUntouchedLegacy?.items[0].weightKg == 40)

        let weightEditor = SessionEditorViewModel(
            session: session,
            sessions: repository,
            preferences: preferences,
            alwaysShowsWeight: true,
            numberLocale: Locale(identifier: "en_US")
        )
        weightEditor.updateWeight("45.5", itemID: legacy.id, setID: weightEditor.items[0].sets[1].id)
        let savedUpgraded = await weightEditor.save()
        #expect(savedUpgraded?.items[0].setWeightsKg == [0, 45.5])
        #expect(savedUpgraded?.items[0].weightKg == 45.5)
    }

    @Test func addsAndRemovesSetsAndDropsEmptyExercisesOnSave() async {
        let first = SessionItemSnapshot(order: 0, exerciseName: "Push-Ups", setReps: [12], setWeightsKg: [0])
        let second = SessionItemSnapshot(order: 1, exerciseName: "Pull-Ups", setReps: [8], setWeightsKg: [0])
        let session = SessionSnapshot(durationSeconds: 600, workoutName: "Full Body", items: [first, second])
        let repository = MockSessionRepository()
        let editor = SessionEditorViewModel(
            session: session,
            sessions: repository,
            numberLocale: Locale(identifier: "en_US")
        )

        editor.addSet(to: second.id)
        #expect(editor.items[1].sets.count == 2)
        editor.updateReps("9", itemID: second.id, setID: editor.items[1].sets[1].id)
        editor.removeSet(editor.items[0].sets[0].id, from: first.id)

        let saved = await editor.save()
        #expect(saved?.items.count == 1)
        #expect(saved?.items[0].exerciseName == "Pull-Ups")
        #expect(saved?.items[0].order == 0)
        #expect(saved?.items[0].setReps == [8, 9])
    }

    @Test func rejectsInvalidInputsZeroSetSessionsAndSaveFailures() async {
        let item = SessionItemSnapshot(order: 0, exerciseName: "Push-Ups", setReps: [12], setWeightsKg: [0])
        let session = SessionSnapshot(durationSeconds: 300, workoutName: "Quick", items: [item])
        let repository = MockSessionRepository()
        let editor = SessionEditorViewModel(
            session: session,
            sessions: repository,
            alwaysShowsWeight: true,
            numberLocale: Locale(identifier: "en_US")
        )

        editor.secondsText = "75"
        #expect(!editor.isSecondsValid)
        #expect(editor.hasInvalidInput)
        #expect(!editor.canSave)

        editor.secondsText = "30"
        editor.updateReps("abc", itemID: item.id, setID: editor.items[0].sets[0].id)
        #expect(editor.hasInvalidInput)
        #expect(!editor.canSave)

        editor.updateReps("12", itemID: item.id, setID: editor.items[0].sets[0].id)
        editor.updateWeight("-5", itemID: item.id, setID: editor.items[0].sets[0].id)
        #expect(editor.hasInvalidInput)
        #expect(!editor.canSave)

        editor.updateWeight("10", itemID: item.id, setID: editor.items[0].sets[0].id)
        #expect(editor.canSave)

        editor.removeSet(editor.items[0].sets[0].id, from: item.id)
        #expect(!editor.hasAtLeastOneSet)
        #expect(!editor.canSave)

        editor.addSet(to: item.id)
        editor.updateReps("15", itemID: item.id, setID: editor.items[0].sets[0].id)
        repository.shouldThrow = true
        let failed = await editor.save()
        #expect(failed == nil)
        #expect(editor.errorMessage != nil)
        #expect(!editor.isSaving)
    }

    @Test func replacesExerciseWhilePreservingSetsAndWeights() async {
        let item = SessionItemSnapshot(
            order: 0,
            exerciseName: "Barbell Bench Press",
            plannedSets: 3,
            plannedReps: 10,
            setReps: [10, 8, 8],
            weightKg: 60,
            setWeightsKg: [60, 62.5, 62.5]
        )
        let session = SessionSnapshot(durationSeconds: 900, workoutName: "Upper", items: [item])
        let sessionRepo = MockSessionRepository()
        let exerciseRepo = MockExerciseRepository()
        let replacement = ExerciseSnapshot(name: "Incline Dumbbell Press", primaryMuscle: "Chest")
        exerciseRepo.stubbedAllExercises = [
            replacement,
            ExerciseSnapshot(name: "Barbell Bench Press", primaryMuscle: "Chest"),
        ]
        let editor = SessionEditorViewModel(
            session: session,
            sessions: sessionRepo,
            exercises: exerciseRepo,
            alwaysShowsWeight: true,
            numberLocale: Locale(identifier: "en_US")
        )

        #expect(!editor.canReplaceExercises)
        await editor.loadExercises()
        #expect(editor.canReplaceExercises)
        #expect(editor.availableExercises.map(\.name) == ["Barbell Bench Press", "Incline Dumbbell Press"])

        editor.replaceExercise(item.id, with: replacement)
        #expect(editor.items[0].exerciseName == "Incline Dumbbell Press")
        #expect(editor.items[0].sets.map(\.repsText) == ["10", "8", "8"])
        #expect(editor.hasChanges)
        #expect(editor.canSave)

        let saved = await editor.save()
        #expect(saved?.items[0].exerciseName == "Incline Dumbbell Press")
        #expect(saved?.items[0].setReps == [10, 8, 8])
        #expect(saved?.items[0].setWeightsKg == [60, 62.5, 62.5])
    }
}
