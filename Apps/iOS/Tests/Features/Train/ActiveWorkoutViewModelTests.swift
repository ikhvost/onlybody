import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutViewModelTests {
    private func model(sets: Int = 2) async -> (ActiveWorkoutViewModel, MockWorkoutRepository, MockSessionRepository) {
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [WorkoutSnapshot(name: "Training", items: [
            WorkoutItemSnapshot(order: 0, sets: sets, restSeconds: 45, exercise: ExerciseSnapshot(name: "A")),
            WorkoutItemSnapshot(order: 1, sets: sets, restSeconds: 60, exercise: ExerciseSnapshot(name: "B")),
            WorkoutItemSnapshot(order: 2, sets: sets, restSeconds: 90, exercise: ExerciseSnapshot(name: "C"))
        ])]
        let sessions = MockSessionRepository()
        let vm = ActiveWorkoutViewModel(workouts: workouts, sessions: sessions, workoutId: workouts.stubbedWorkouts[0].id,
                                        time: ManualWorkoutTimeSource())
        await vm.load()
        return (vm, workouts, sessions)
    }

    @Test func preparationDoesNotStartOrChangeTemplateAndStartsInEditedOrder() async {
        let (vm, workouts, _) = await model()
        defer { vm.cleanup() }
        let original = workouts.stubbedWorkouts[0]
        let first = vm.items[0].id
        let second = vm.items[1].id
        vm.moveExercise(second, to: first)
        vm.replaceExercise(second, with: ExerciseSnapshot(name: "Replacement"))
        #expect(!vm.hasStarted)
        #expect(vm.showsExerciseList)
        #expect(vm.elapsedSeconds == 0)
        #expect(workouts.savedWorkouts.isEmpty)
        #expect(workouts.stubbedWorkouts[0] == original)
        vm.beginSession()
        #expect(vm.currentItemID == second)
        #expect(vm.viewedItemID == second)
        #expect(!vm.showsExerciseList)
        #expect(vm.items[0].sets == 2)
        #expect(vm.items[0].restSeconds == 60)
    }

    @Test func arbitraryNavigationAndSetsDoNotChangeCurrentExercise() async {
        let (vm, _, _) = await model()
        defer { vm.cleanup() }
        vm.beginSession()
        let current = vm.currentItemID
        let other = vm.items[1].id
        vm.showExercise(other)
        vm.toggleSet(WorkoutSetID(itemID: other, index: 1))
        vm.showList()
        await vm.load()
        #expect(vm.currentItemID == current)
        #expect(vm.viewedItemID == other)
        #expect(vm.completedCount(for: other) == 1)
        #expect(vm.restTimer.remainingSeconds == 60)
        vm.resume()
        #expect(vm.viewedItemID == current)
    }

    @Test func completedRowsRemainEditableAndSurviveReorderAndUndo() async {
        let (vm, _, sessions) = await model()
        defer { vm.cleanup() }
        vm.beginSession()
        let first = vm.items[0].id
        let key = WorkoutSetID(itemID: first, index: 0)
        vm.enterWeight("25", for: key)
        vm.toggleSet(key)
        vm.enterWeight("30", for: key)
        vm.enterReps("9", for: key)
        vm.moveExercise(first, to: vm.items[2].id)
        #expect(vm.currentItemID == first)
        #expect(vm.row(key).weightKg == 30)
        #expect(vm.restTimer.remainingSeconds == 45)
        #expect(!vm.canReplace(first))
        vm.replaceExercise(first, with: ExerciseSnapshot(name: "Forbidden"))
        #expect(vm.items.last?.exercise?.name == "A")
        vm.toggleSet(key)
        #expect(vm.canReplace(first))
        #expect(vm.row(key).weightKg == 30)
        #expect(!vm.restTimer.isActive)
        vm.toggleSet(key)
        await vm.endSession()
        #expect(sessions.savedSessions.first?.items.last?.setReps == [9])
        #expect(sessions.savedSessions.first?.items.last?.setWeightsKg == [30])
    }

    @Test func advancementSkipsCompletedAndWrapsAroundReorderedExercises() async {
        let (vm, _, _) = await model(sets: 1)
        defer { vm.cleanup() }
        vm.beginSession()
        let first = vm.items[0].id
        let second = vm.items[1].id
        let third = vm.items[2].id
        vm.showExercise(second)
        vm.toggleSet(WorkoutSetID(itemID: second, index: 0))
        vm.showExercise(first)
        vm.moveExercise(first, to: third)
        vm.toggleSet(WorkoutSetID(itemID: first, index: 0))
        #expect(vm.currentItemID == third)
        #expect(vm.viewedItemID == third)
        #expect(vm.restTimer.remainingSeconds == 45)
    }

    @Test func lastCheckDoesNotSaveAndUndoReopensQueue() async {
        let (vm, _, sessions) = await model(sets: 1)
        defer { vm.cleanup() }
        vm.beginSession()
        for item in vm.items { vm.toggleSet(WorkoutSetID(itemID: item.id, index: 0)) }
        #expect(vm.allSetsCompleted)
        #expect(vm.showsExerciseList)
        #expect(!vm.isComplete)
        #expect(sessions.savedSessions.isEmpty)
        let key = WorkoutSetID(itemID: vm.items[0].id, index: 0)
        vm.enterReps("8", for: key)
        vm.toggleSet(key)
        #expect(!vm.allSetsCompleted)
        #expect(vm.currentItemID == key.itemID)
        vm.toggleSet(key)
        await vm.endSession()
        await vm.retrySave()
        #expect(sessions.savedSessions.count == 1)
        #expect(sessions.savedSessions[0].items[0].setReps == [8])
    }

    @Test func replacementClearsDraftInputsAndKeepsPlan() async {
        let (vm, _, _) = await model()
        defer { vm.cleanup() }
        let item = vm.items[0]
        let key = WorkoutSetID(itemID: item.id, index: 1)
        vm.enterWeight("10", for: key)
        vm.enterReps("8", for: key)
        vm.replaceExercise(item.id, with: ExerciseSnapshot(name: "New"))
        #expect(vm.items[0].id == item.id)
        #expect(vm.items[0].targetReps == item.targetReps)
        #expect(vm.items[0].sets == item.sets)
        #expect(vm.row(key).weightKg == 0)
        #expect(vm.row(key).reps == item.targetReps)
        #expect(!vm.showsWeight)
    }

    @Test func duplicateNamesKeepIndependentResultsAndNonconsecutiveSetsSaveInOrder() async {
        let (vm, _, sessions) = await model(sets: 3)
        defer { vm.cleanup() }
        vm.replaceExercise(vm.items[1].id, with: vm.items[0].exercise ?? ExerciseSnapshot())
        vm.beginSession()
        for (index, item) in vm.items.prefix(2).enumerated() {
            let key = WorkoutSetID(itemID: item.id, index: 2 - index)
            vm.enterWeight(String(20 + index * 10), for: key)
            vm.toggleSet(key)
        }
        await vm.endSession()
        #expect(sessions.savedSessions[0].items[0].setWeightsKg == [20])
        #expect(sessions.savedSessions[0].items[1].setWeightsKg == [30])
    }

    @Test func missingAndFailedLoadsRemainRecoverable() async {
        let workouts = MockWorkoutRepository()
        let vm = ActiveWorkoutViewModel(workouts: workouts, sessions: MockSessionRepository(), workoutId: UUID())
        await vm.load()
        #expect(vm.errorMessage != nil)
        vm.beginSession()
        #expect(!vm.hasStarted)
        workouts.shouldThrow = true
        await vm.load()
        #expect(vm.errorMessage != nil)
    }

    @Test func completionSummaryPopulatesOnEndSessionWithConfiguredBrand() async {
        let workouts = MockWorkoutRepository()
        let exercise = ExerciseSnapshot(name: "Push-Ups", primaryMuscle: "Chest", secondaryMuscles: ["Triceps"])
        workouts.stubbedWorkouts = [WorkoutSnapshot(name: "Push", items: [
            WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 12, exercise: exercise)
        ])]
        let sessions = MockSessionRepository()
        let prefs = WorkoutPreferences(weightUnit: .pounds)
        let vm = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workouts.stubbedWorkouts[0].id,
            time: ManualWorkoutTimeSource(),
            preferences: prefs,
            integrations: ActiveWorkoutIntegrations(
                productBrand: .onlyWeights,
                productDisplayName: "OnlyWeights"
            )
        )
        defer { vm.cleanup() }
        await vm.load()
        vm.beginSession()
        let key = WorkoutSetID(itemID: vm.items[0].id, index: 0)
        vm.enterReps("10", for: key)
        vm.toggleSet(key)
        await vm.endSession()
        #expect(vm.productBrand == .onlyWeights)
        #expect(vm.weightUnit == .pounds)
        #expect(vm.completionSummary?.completedSets == 1)
        #expect(vm.completionSummary?.totalReps == 10)
        #expect(vm.completionSummary?.muscleSummary.higherVolume == ["Chest"])
    }

    @Test func keepsScreenAwakeTracksActiveSessionStateAndPreference() async {
        let workouts = MockWorkoutRepository()
        let workout = WorkoutSnapshot(name: "Core", items: [
            WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 30, restSeconds: 45, exercise: ExerciseSnapshot(name: "Plank"))
        ])
        workouts.stubbedWorkouts = [workout]
        let sessions = MockSessionRepository()
        let preferences = WorkoutPreferences()
        let time = ManualWorkoutTimeSource()
        let vm = ActiveWorkoutViewModel(
            workouts: workouts, sessions: sessions, workoutId: workout.id,
            time: time, preferences: preferences
        )
        defer { vm.cleanup() }
        await vm.load()
        #expect(!vm.keepsScreenAwake)

        vm.beginSession()
        #expect(vm.keepsScreenAwake)

        vm.startHoldTimer()
        #expect(vm.isHoldTimerActive)
        #expect(vm.keepsScreenAwake)

        time.advance(seconds: 5)
        vm.stopHoldTimer()
        #expect(vm.isRestActive)
        #expect(vm.keepsScreenAwake)

        vm.showList()
        #expect(vm.keepsScreenAwake)

        preferences.keepsScreenAwake = false
        #expect(!vm.keepsScreenAwake)

        preferences.keepsScreenAwake = true
        #expect(vm.keepsScreenAwake)

        await vm.endSession()
        #expect(!vm.keepsScreenAwake)

        let discardVM = ActiveWorkoutViewModel(
            workouts: workouts, sessions: sessions, workoutId: workout.id,
            time: ManualWorkoutTimeSource(), preferences: preferences
        )
        defer { discardVM.cleanup() }
        await discardVM.load()
        discardVM.beginSession()
        #expect(discardVM.keepsScreenAwake)
        #expect(await discardVM.discardSession())
        #expect(!discardVM.keepsScreenAwake)

        let inProgressSnapshot = ActiveWorkoutSnapshot(
            sessionID: UUID(), workout: workout, startedAt: Date(timeIntervalSince1970: 1_700_000_000), showsExerciseList: false,
            rows: [:], previousPerformances: [:], previousOccurrence: [:], revealedWeightExercises: []
        )
        let restoredActive = ActiveWorkoutViewModel(
            workouts: workouts, sessions: sessions, workoutId: workout.id,
            time: ManualWorkoutTimeSource(), preferences: preferences, recovery: inProgressSnapshot
        )
        defer { restoredActive.cleanup() }
        await restoredActive.load()
        #expect(restoredActive.keepsScreenAwake)

        let completedSnapshot = ActiveWorkoutSnapshot(
            sessionID: UUID(), workout: workout, startedAt: Date(timeIntervalSince1970: 1_700_000_000),
            finishedAt: Date(timeIntervalSince1970: 1_700_000_600), showsExerciseList: false,
            rows: [:], previousPerformances: [:], previousOccurrence: [:], revealedWeightExercises: []
        )
        let restoredComplete = ActiveWorkoutViewModel(
            workouts: workouts, sessions: sessions, workoutId: workout.id,
            time: ManualWorkoutTimeSource(), preferences: preferences, recovery: completedSnapshot
        )
        defer { restoredComplete.cleanup() }
        await restoredComplete.load()
        #expect(!restoredComplete.keepsScreenAwake)
    }

    @Test func appleHealthWritesCompletedWorkoutOnlyWhenEnabledAndNeverBlocksLocalSave() async {
        let workouts = MockWorkoutRepository()
        let workout = WorkoutSnapshot(name: "Push Day", items: [
            WorkoutItemSnapshot(order: 0, sets: 1, targetReps: 10, restSeconds: 45, exercise: ExerciseSnapshot(name: "Push-Up"))
        ])
        workouts.stubbedWorkouts = [workout]

        let enabledSessions = MockSessionRepository()
        let healthWorkouts = MockHealthWorkoutClient()
        let enabledPreferences = WorkoutPreferences(isAppleHealthEnabled: true)
        let time = ManualWorkoutTimeSource()
        let enabledVM = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: enabledSessions,
            workoutId: workout.id,
            time: time,
            preferences: enabledPreferences,
            integrations: ActiveWorkoutIntegrations(
                healthWorkouts: healthWorkouts,
                healthActivityType: .traditionalStrengthTraining
            )
        )
        defer { enabledVM.cleanup() }
        await enabledVM.load()
        enabledVM.beginSession()
        let startDate = time.now
        time.advance(seconds: 120)
        enabledVM.toggleSet(WorkoutSetID(itemID: enabledVM.items[0].id, index: 0))
        await enabledVM.endSession()

        #expect(enabledVM.saveState == .saved)
        #expect(healthWorkouts.savedWorkouts.count == 1)
        let saved = healthWorkouts.savedWorkouts[0]
        #expect(saved.sessionID == enabledVM.sessionID)
        #expect(saved.workoutName == "Push Day")
        #expect(saved.activityType == .traditionalStrengthTraining)
        #expect(saved.startDate == startDate)
        #expect(saved.endDate > saved.startDate)

        let disabledHealth = MockHealthWorkoutClient()
        let disabledVM = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: ManualWorkoutTimeSource(),
            preferences: WorkoutPreferences(isAppleHealthEnabled: false),
            integrations: ActiveWorkoutIntegrations(
                healthWorkouts: disabledHealth
            )
        )
        defer { disabledVM.cleanup() }
        await disabledVM.load()
        disabledVM.beginSession()
        disabledVM.toggleSet(WorkoutSetID(itemID: disabledVM.items[0].id, index: 0))
        await disabledVM.endSession()
        #expect(disabledVM.saveState == .saved)
        #expect(disabledHealth.savedWorkouts.isEmpty)

        let failingHealth = MockHealthWorkoutClient()
        failingHealth.saveShouldThrow = true
        let failingVM = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: ManualWorkoutTimeSource(),
            preferences: WorkoutPreferences(isAppleHealthEnabled: true),
            integrations: ActiveWorkoutIntegrations(
                healthWorkouts: failingHealth
            )
        )
        defer { failingVM.cleanup() }
        await failingVM.load()
        failingVM.beginSession()
        failingVM.toggleSet(WorkoutSetID(itemID: failingVM.items[0].id, index: 0))
        await failingVM.endSession()
        #expect(failingVM.saveState == .saved)
        #expect(failingHealth.savedWorkouts.isEmpty)

        let emptyHealth = MockHealthWorkoutClient()
        let emptyVM = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: ManualWorkoutTimeSource(),
            preferences: WorkoutPreferences(isAppleHealthEnabled: true),
            integrations: ActiveWorkoutIntegrations(
                healthWorkouts: emptyHealth
            )
        )
        defer { emptyVM.cleanup() }
        await emptyVM.load()
        emptyVM.beginSession()
        await emptyVM.endSession()
        #expect(emptyVM.saveState == .noCompletedSets)
        #expect(emptyHealth.savedWorkouts.isEmpty)
    }
}
