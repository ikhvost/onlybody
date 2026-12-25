import Foundation
import Observation

@MainActor
@Observable
final class SessionBuilderViewModel {
    private let locale: @MainActor () -> Locale
    private let workoutsRepository: any WorkoutRepository
    private let exercisesRepository: any ExerciseRepository
    private let smartGenerator: SmartWorkoutGenerator
    private let onScheduleChanged: @MainActor () async -> Void

    private var smartContext: SmartEditorContext?
    var isDailySmart: Bool { smartContext != nil }
    var canSave: Bool {
        !isLoading && !isSaving && !isRerolling && !hasInvalidNumbers && (!isDailySmart || !movements.isEmpty) && movements.allSatisfy {
            (1...Int(Int32.max)).contains($0.sets) && (1...Int(Int32.max)).contains($0.reps)
                && (0...Int(Int32.max)).contains($0.restSeconds)
        }
    }
    var minimumRest: Int { isDailySmart ? 0 : 15 }
    private(set) var savedWorkout: WorkoutSnapshot?
    private var isPopulating = false
    private var generatedConfiguration: SmartWorkoutConfiguration?
    private var initialDraft: BuilderDraft?
    var hasUnsavedChanges: Bool { initialDraft != draft || smartContext?.requiresSave == true }

    private var draft: BuilderDraft {
        BuilderDraft(name: name, mode: mode, targets: Set(targetMuscleGroups),
                     movements: movements, durationMinutes: durationMinutes, restSeconds: restSeconds, days: Set(scheduledDays))
    }

    private let requestedWorkoutID: UUID?
    private(set) var editingWorkout: WorkoutSnapshot?

    var numberDrafts = MovementNumberDraftStore()
    var numberInputs: [String: String] {
        get { numberDrafts.inputs }
        set { numberDrafts.inputs = newValue }
    }
    var numberErrors: Set<String> {
        get { numberDrafts.errors }
        set { numberDrafts.errors = newValue }
    }
    var hasInvalidNumbers: Bool { numberDrafts.hasErrors }
    var name: String = ""
    private(set) var mode: WorkoutMode = .manual
    var targetMuscleGroups: [String] = [] { didSet { refreshSmartMovements() } }
    var movements: [MovementConfig] = []
    var scheduledDays: [String] = []
    private(set) var durationMinutes = 30
    private(set) var restSeconds = 45
    var hasMixedRest: Bool { movements.contains { $0.restSeconds != restSeconds } }
    private(set) var isLoading = false
    var isSaving = false
    private var errorResource: LocalizedStringResource?
    var errorMessage: String? { errorResource.map { locale().string($0) } }
    var allExercises: [ExerciseSnapshot] = []
    private(set) var isRerolling = false
    private var hasNoAlternative = false
    var rerollMessage: String? { hasNoAlternative ? locale().string(.smartNoAlternative) : nil }
    var canReroll: Bool { isDailySmart && !isLoading && !isSaving && !isRerolling && !allExercises.isEmpty }
    var muscleSummary: WorkoutMuscleSummary { WorkoutMuscleSummaryCalculator().calculate(items: workoutItems) }

    let dayNames = Weekdays.shortNames

    func clearError() { errorResource = nil }

    var isEditMode: Bool {
        smartContext?.isExisting ?? (editingWorkout != nil || requestedWorkoutID != nil)
    }

    var estimatedDurationSeconds: Int {
        if isDailySmart { return SmartPrescription().seconds(workoutItems) }
        let estimator = WorkoutDurationEstimator()
        return movements.reduce(0) { total, movement in
            estimator.adding(
                estimator.seconds(sets: movement.sets, reps: movement.reps, restSeconds: movement.restSeconds, isTimed: movement.isTimed),
                to: total
            )
        }
    }

    var estimatedDurationMinutes: Int {
        max(1, Int(ceil(Double(estimatedDurationSeconds) / 60.0)))
    }

    init(
        workouts: any WorkoutRepository,
        exercises: any ExerciseRepository,
        workout: WorkoutSnapshot? = nil,
        targetMuscleGroups: [String] = [],
        workoutID: UUID? = nil,
        generator: SmartWorkoutGenerator = SmartWorkoutGenerator(),
        smartContext: SmartEditorContext? = nil,
        locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent },
        onScheduleChanged: @escaping @MainActor () async -> Void = {}
    ) {
        self.locale = locale
        self.requestedWorkoutID = workoutID
        self.workoutsRepository = workouts
        self.exercisesRepository = exercises
        self.smartGenerator = generator
        self.onScheduleChanged = onScheduleChanged
        self.smartContext = smartContext
        self.editingWorkout = smartContext?.workout ?? workout
        self.targetMuscleGroups = targetMuscleGroups

        if let workout = smartContext?.workout ?? workout {
            populateFrom(workout)
        } else if !targetMuscleGroups.isEmpty {
            mode = .smart
        }
        initialDraft = draft
        if editingWorkout != nil {
            generatedConfiguration = SmartWorkoutConfiguration(targetMuscleGroups: self.targetMuscleGroups,
                                                                durationMinutes: durationMinutes, restSeconds: restSeconds)
        }
    }

    func loadExercises() async {
        guard !isLoading else { return }
        isLoading = true
        errorResource = nil
        defer { isLoading = false }
        do {
            allExercises = try await exercisesRepository.allExercises()
            if let requestedWorkoutID, editingWorkout == nil {
                guard let saved = try await workoutsRepository.workout(by: requestedWorkoutID) else {
                    errorResource = .uiWorkoutNotFound
                    return
                }
                editingWorkout = saved
                populateFrom(saved)
                initialDraft = draft
                generatedConfiguration = SmartWorkoutConfiguration(targetMuscleGroups: targetMuscleGroups,
                                                                    durationMinutes: durationMinutes, restSeconds: restSeconds)
            }
            refreshSmartMovements()
        } catch {
            errorResource = .uiCouldNotLoadExercises
        }
    }

    func addMovement(_ exercise: ExerciseSnapshot) {
        let config = MovementConfig(exercise: exercise, reps: exercise.measurement.defaultTarget, restSeconds: restSeconds)
        movements.append(config)
    }

    /// Replaces the current daily draft immediately. Persistence remains an explicit save/start action.
    func reroll(seed: UInt64 = .random(in: .min ... .max)) async {
        guard canReroll, let configuration = smartContext?.workout.smartSettings?.configuration else { return }
        isRerolling = true
        hasNoAlternative = false
        defer { isRerolling = false }
        let catalog = allExercises
        let items = workoutItems
        let result = await Task.detached(priority: .userInitiated) {
            SmartWorkoutReroller().reroll(configuration: configuration, exercises: catalog, currentItems: items, seed: seed)
        }.value
        guard !Task.isCancelled else { return }
        guard let result else {
            hasNoAlternative = true
            return
        }
        movements = result.movements.map {
            MovementConfig(exercise: $0.exercise, sets: $0.sets, reps: $0.reps, restSeconds: $0.restSeconds)
        }
        numberDrafts.reset()
    }

    func setDurationMinutes(_ value: Int) {
        guard !isDailySmart, mode == .smart, WorkoutTimingOptions.durations.contains(value) else { return }
        durationMinutes = value
        refreshSmartMovements()
    }

    func setDefaultRestSeconds(_ value: Int) {
        guard WorkoutTimingOptions.rests.contains(value) else { return }
        restSeconds = value
        for index in movements.indices { movements[index].restSeconds = value }
        numberDrafts.clearSuffix(".Rest")
        refreshSmartMovements()
    }

    func removeMovement(_ id: UUID) {
        movements.removeAll { $0.id == id }
        numberDrafts.removeAll(for: id)
    }

    /// Cancelling a movement sheet discards its numeric edits, including invalid input.
    func restoreMovement(_ original: MovementConfig) {
        numberDrafts.removeAll(for: original.id)
        guard let index = movements.firstIndex(where: { $0.id == original.id }) else { return }
        movements[index] = original
    }

    func moveMovement(_ id: UUID, to targetID: UUID) {
        guard !isSaving, !hasInvalidNumbers, let from = movements.firstIndex(where: { $0.id == id }),
              let to = movements.firstIndex(where: { $0.id == targetID }), from != to else { return }
        movements.insert(movements.remove(at: from), at: to)
    }

    func replaceMovement(_ id: UUID, with exercise: ExerciseSnapshot) {
        endRepsEditing(id)
        guard !isSaving, !hasInvalidNumbers, let index = movements.firstIndex(where: { $0.id == id }) else { return }
        if movements[index].exercise.measurement != exercise.measurement {
            movements[index].reps = exercise.measurement.defaultTarget
            numberDrafts.clearField(.reps, for: id)
        }
        movements[index].exercise = exercise
    }

    func setSets(_ value: Int, forMovement id: UUID) {
        guard let index = movements.firstIndex(where: { $0.id == id }) else { return }
        movements[index].sets = max(1, value)
    }

    func setReps(_ value: Int, forMovement id: UUID) {
        guard let index = movements.firstIndex(where: { $0.id == id }) else { return }
        movements[index].reps = max(1, value)
    }

    func setRest(_ value: Int, forMovement id: UUID) {
        guard let index = movements.firstIndex(where: { $0.id == id }) else { return }
        movements[index].restSeconds = max(minimumRest, value)
    }

    func numberText(_ field: String, movement: MovementConfig) -> String {
        numberDrafts.text(field, movement: movement)
    }

    func numberHasError(_ field: String, id: UUID) -> Bool {
        numberDrafts.hasError(field, id: id)
    }

    /// Clears valid repetitions on focus without changing the workout prescription.
    func beginRepsEditing(_ id: UUID) {
        guard let movement = movements.first(where: { $0.id == id }) else { return }
        numberDrafts.beginRepsEditing(id: id, currentReps: movement.reps)
    }

    /// Restores the value from focus entry if repetitions are empty. Repeated calls are harmless.
    func endRepsEditing(_ id: UUID) {
        guard let original = numberDrafts.endRepsEditing(id: id),
              movements.contains(where: { $0.id == id }) else { return }
        setReps(original, forMovement: id)
    }

    /// Finalizes numeric input before committing a movement or leaving its editor.
    func endNumberEditing() {
        for id in numberDrafts.takeAllEditingRepsIDs() { endRepsEditing(id) }
    }

    func enterNumber(_ text: String, field: String, id: UUID) {
        guard movements.contains(where: { $0.id == id }) else { return }
        guard let value = numberDrafts.enter(text, field: field, id: id, minimumRest: minimumRest) else { return }
        switch field {
        case MovementNumberField.sets.rawValue: setSets(value, forMovement: id)
        case MovementNumberField.reps.rawValue: setReps(value, forMovement: id)
        default: setRest(value, forMovement: id)
        }
    }

    func stepNumber(_ field: String, id: UUID, increasing: Bool) {
        endNumberEditing()
        guard let movement = movements.first(where: { $0.id == id }) else { return }
        let value = field == "Sets" ? movement.sets : field == "Reps" ? movement.reps : movement.restSeconds
        let step = field == "Rest" ? 15 : (field == "Reps" && movement.isTimed ? 5 : 1)
        let next = max(field == "Rest" ? minimumRest : 1, min(Int(Int32.max), value + (increasing ? step : -step)))
        enterNumber(String(next), field: field, id: id)
    }

    func toggleDay(_ day: String) {
        if let index = scheduledDays.firstIndex(of: day) {
            scheduledDays.remove(at: index)
        } else {
            scheduledDays.append(day)
        }
    }

    func deleteWorkout() async -> Bool {
        guard let editingWorkout, !isSaving, !isRerolling else { return false }
        isSaving = true
        errorResource = nil
        defer { isSaving = false }
        do {
            try await workoutsRepository.delete(by: editingWorkout.id)
            await onScheduleChanged()
            return true
        } catch {
            errorResource = .uiCouldNotDeleteWorkoutYourTrainingHistoryIsUnchanged
            return false
        }
    }

    func save() async -> Bool {
        endNumberEditing()
        guard canSave, requestedWorkoutID == nil || editingWorkout != nil else { return false }
        isSaving = true
        errorResource = nil
        defer { isSaving = false }

        do {
            if !isEditMode && mode == .smart && targetMuscleGroups.isEmpty {
                errorResource = .uiNoExercisesMatchTryDifferentMuscleGroups
                return false
            }

            refreshSmartMovements()
            applySmartTimeBudget()
            if mode == .smart && movements.isEmpty {
                errorResource = .uiNoExercisesMatchTryDifferentMuscleGroups
                return false
            }

            var workout: WorkoutSnapshot
            if let existing = editingWorkout {
                workout = existing
            } else {
                workout = WorkoutSnapshot()
            }

            workout.name = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? locale().string(.uiMySession)
                : name.trimmingCharacters(in: .whitespacesAndNewlines)
            workout.mode = mode.rawValue
            workout.durationMinutes = mode == .smart ? durationMinutes : nil
            workout.restSeconds = restSeconds
            workout.scheduledDays = scheduledDays
            workout.targetMuscleGroups = targetMuscleGroups

            workout.items = workoutItems

            if var context = smartContext {
                context.variant.items = workout.items
                context.variant.estimatedSeconds = estimatedDurationSeconds
                context.variant.uncoveredNeeds = []
                try await workoutsRepository.save(workout, dailyVariant: context.variant)
                smartContext = SmartEditorContext(workout: workout, variant: context.variant,
                                                  isExisting: true, requiresSave: false)
            } else {
                try await workoutsRepository.save(workout)
            }
            savedWorkout = workout
            editingWorkout = workout
            initialDraft = draft
            await onScheduleChanged()
            return true
        } catch {
            errorResource = .uiCouldNotSaveSession
            return false
        }
    }

    func refreshSmartMovements() {
        guard !isDailySmart, !isPopulating, mode == .smart, !targetMuscleGroups.isEmpty, !allExercises.isEmpty else { return }
        let config = SmartWorkoutConfiguration(targetMuscleGroups: targetMuscleGroups,
                                               durationMinutes: durationMinutes, restSeconds: restSeconds)
        guard generatedConfiguration != config || movements.isEmpty else {
            applySmartTimeBudget()
            return
        }
        movements = smartGenerator.generate(config: config, from: allExercises).map {
            MovementConfig(exercise: $0.exercise, sets: $0.sets, reps: $0.reps, restSeconds: $0.restSeconds)
        }
        generatedConfiguration = config
        numberDrafts.reset()
    }

    /// Keeps complete exercises, preserving their IDs and edited parameters within the budget.
    func applySmartTimeBudget() {
        guard !isDailySmart, mode == .smart else { return }
        let estimator = WorkoutDurationEstimator()
        let budget = estimator.budget(minutes: durationMinutes)
        var total = 0
        movements = movements.filter { movement in
            let seconds = estimator.seconds(
                sets: movement.sets,
                reps: movement.reps,
                restSeconds: movement.restSeconds,
                isTimed: movement.isTimed
            )
            guard seconds <= budget - total else { return false }
            total += seconds
            return true
        }
        numberDrafts.retain(ids: Set(movements.map(\.id)))
    }

    private var workoutItems: [WorkoutItemSnapshot] {
        movements.enumerated().map { index, movement in
            WorkoutItemSnapshot(id: movement.id, order: index, sets: movement.sets, targetReps: movement.reps,
                                restSeconds: movement.restSeconds, exercise: movement.exercise)
        }
    }

    private func populateFrom(_ workout: WorkoutSnapshot) {
        isPopulating = true
        defer { isPopulating = false }
        name = workout.name
        mode = WorkoutMode(rawValue: workout.mode) ?? .manual
        targetMuscleGroups = workout.targetMuscleGroups
        scheduledDays = workout.scheduledDays
        durationMinutes = workout.durationMinutes ?? 30
        let savedRests = Set(workout.items.map(\.restSeconds))
        restSeconds = workout.restSeconds ?? (savedRests.count == 1 ? savedRests.first ?? 45 : 45)

        movements = workout.items.sorted { $0.order < $1.order }.compactMap { item in
            guard let exercise = item.exercise else { return nil }
            return MovementConfig(
                id: item.id,
                exercise: exercise,
                sets: item.sets,
                reps: item.targetReps,
                restSeconds: item.restSeconds
            )
        }
    }
}
