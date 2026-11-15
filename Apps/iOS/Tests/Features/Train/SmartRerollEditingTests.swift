import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SmartRerollEditingTests {
    private func context(exercises: [ExerciseSnapshot]) -> SmartEditorContext {
        let configuration = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 30, equipmentMode: .standardGym)
        let plan = SmartSelectionGenerator().plan(configuration: configuration, from: exercises)
        let settings = SmartWorkoutSettings(configuration: configuration,
            mainExerciseNames: plan.movements.filter { $0.exercise.smartMetadata?.role == .main }.map(\.exercise.name))
        let workout = WorkoutSnapshot(name: "Daily", mode: WorkoutMode.smart.rawValue, targetMuscleGroups: ["Full Body"],
            durationMinutes: 30, smartSettings: settings, items: plan.items)
        let daily = SmartDailyVariant(workoutID: workout.id, localDay: SmartPlanningClock().localDay(at: .now),
            settingsRevision: settings.revision, items: workout.items, estimatedSeconds: plan.estimatedSeconds,
            uncoveredNeeds: plan.uncoveredNeeds, createdAt: .now)
        return SmartEditorContext(workout: workout, variant: daily, isExisting: true, requiresSave: false)
    }

    @Test func replacesManualEditsWithoutWritingAndSavesTheChosenDay() async throws {
        let catalog = try BundledExerciseCatalog.load(from: #require(Bundle.main.url(forResource: "default", withExtension: "store")))
        let context = context(exercises: catalog)
        let workouts = MockWorkoutRepository()
        let exercises = MockExerciseRepository()
        exercises.stubbedAllExercises = catalog
        let editor = SessionBuilderViewModel(workouts: workouts, exercises: exercises, smartContext: context)
        await editor.loadExercises()
        let first = try #require(editor.movements.first)
        editor.setSets(99, forMovement: first.id)
        editor.enterNumber("invalid", field: "Reps", id: first.id)
        editor.name = "My daily plan"
        editor.toggleDay("Mon")
        await editor.reroll(seed: 42)
        #expect(editor.rerollMessage == nil)
        #expect(!editor.isRerolling && editor.canSave)
        #expect(editor.numberInputs.isEmpty && !editor.hasInvalidNumbers)
        #expect(editor.movements.allSatisfy { $0.sets < 99 })
        #expect(Set(editor.movements.map(\.exercise.name)) != Set(context.workout.items.compactMap { $0.exercise?.name }))
        #expect(editor.name == "My daily plan" && editor.scheduledDays == ["Mon"])
        #expect(editor.hasUnsavedChanges)
        #expect(workouts.savedWorkouts.isEmpty && workouts.savedVariants.isEmpty)
        workouts.shouldThrow = true
        #expect(await editor.save() == false)
        #expect(editor.hasUnsavedChanges)
        workouts.shouldThrow = false
        #expect(await editor.save())
        let saved = try #require(workouts.savedWorkouts.last)
        let variant = try #require(workouts.savedVariants.last)
        #expect(saved.items == variant.items)
        #expect(saved.smartSettings == context.workout.smartSettings)
        #expect(variant.id == context.variant.id)
        #expect(editor.muscleSummary == WorkoutMuscleSummaryCalculator().calculate(items: saved.items))
        workouts.stubbedWorkouts = [saved]
        let variants = MockSmartDailyVariantRepository()
        variants.variants = [variant]
        let reopened = SmartSelectionViewModel(workouts: workouts, exercises: exercises, variants: variants,
                                               workoutID: saved.id, opensPreview: true, now: { variant.createdAt })
        await reopened.load()
        #expect(reopened.editorContext?.workout.items == saved.items)
        #expect(variants.writes.isEmpty)
    }

    @Test func noAlternativeKeepsTheWholeDraft() async throws {
        let unknown = ExerciseSnapshot(name: "Fixture unknown", primaryMuscle: "Chest")
        let context = context(exercises: [unknown])
        let workouts = MockWorkoutRepository()
        let editor = SessionBuilderViewModel(workouts: workouts, exercises: MockExerciseRepository(), smartContext: context)
        editor.allExercises = [unknown]
        editor.addMovement(unknown)
        let first = try #require(editor.movements.first)
        editor.setSets(7, forMovement: first.id)
        let movements = editor.movements
        let summary = editor.muscleSummary
        await editor.reroll(seed: 1)
        #expect(editor.rerollMessage != nil)
        #expect(editor.movements.map(\.id) == movements.map(\.id))
        #expect(editor.muscleSummary == summary)
        #expect(workouts.savedWorkouts.isEmpty)
        #expect(!editor.isRerolling)
    }

    @Test func manualEditorDoesNotOfferReroll() async {
        let editor = SessionBuilderViewModel(workouts: MockWorkoutRepository(), exercises: MockExerciseRepository())
        editor.addMovement(ExerciseSnapshot(name: "Fixture", primaryMuscle: "Chest"))
        #expect(!editor.canReroll)
        let summary = editor.muscleSummary
        await editor.reroll(seed: 1)
        #expect(editor.muscleSummary == summary)
    }
}
