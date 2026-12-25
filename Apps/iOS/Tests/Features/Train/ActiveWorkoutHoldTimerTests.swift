import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutHoldTimerTests {
    private func makeWorkout(exerciseName: String, sets: Int = 2, targetReps: Int = 30, restSeconds: Int = 45) -> WorkoutSnapshot {
        WorkoutSnapshot(
            name: "Isometric",
            items: [
                WorkoutItemSnapshot(
                    order: 0,
                    sets: sets,
                    targetReps: targetReps,
                    restSeconds: restSeconds,
                    exercise: ExerciseSnapshot(name: exerciseName, primaryMuscle: "Core")
                )
            ]
        )
    }

    @Test func timedDetectionMatchesPlankAndCarries() async {
        let plank = makeWorkout(exerciseName: "Plank")
        let carry = makeWorkout(exerciseName: "Dumbbell Farmer Carry", targetReps: 40)
        let pushUps = makeWorkout(exerciseName: "Standard Push-Ups", targetReps: 12)
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [plank, carry, pushUps]

        let plankVM = ActiveWorkoutViewModel(workouts: workouts, sessions: MockSessionRepository(), workoutId: plank.id)
        await plankVM.load()
        #expect(plankVM.isCurrentExerciseTimed)

        let carryVM = ActiveWorkoutViewModel(workouts: workouts, sessions: MockSessionRepository(), workoutId: carry.id)
        await carryVM.load()
        #expect(carryVM.isCurrentExerciseTimed)

        let pushVM = ActiveWorkoutViewModel(workouts: workouts, sessions: MockSessionRepository(), workoutId: pushUps.id)
        await pushVM.load()
        #expect(!pushVM.isCurrentExerciseTimed)
        #expect(!pushVM.canStartHoldTimer)
    }

    @Test func stopRecordsElapsedSecondsCompletesSetStartsRestAndRespectsSoundPreference() async {
        let time = ManualWorkoutTimeSource()
        let preferences = WorkoutPreferences()
        let workout = makeWorkout(exerciseName: "Plank", sets: 2, targetReps: 30, restSeconds: 60)
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        var cues = 0
        let alerts = WorkoutRestAlerts(
            time: time,
            isEnabled: { preferences.isTimerSoundEnabled },
            playCue: { cues += 1 }
        )
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            preferences: preferences,
            integrations: ActiveWorkoutIntegrations(
                restAlerts: alerts
            )
        )

        await model.load()
        model.beginSession()
        #expect(model.canStartHoldTimer)
        #expect(model.holdTimerTargetSeconds == 30)

        model.startHoldTimer()
        #expect(model.isHoldTimerActive)
        #expect(!model.canStartHoldTimer)

        time.advance(seconds: 38)
        model.synchronizeRest()
        #expect(model.holdStartCueCount == 1)
        #expect(model.holdTargetCueCount == 1)
        #expect(cues == 1)
        #expect(model.holdTimer.elapsedSeconds == 35)

        model.stopHoldTimer()
        let firstSetID = WorkoutSetID(itemID: workout.items[0].id, index: 0)
        #expect(!model.isHoldTimerActive)
        #expect(model.row(firstSetID).isDone)
        #expect(model.row(firstSetID).reps == 35)
        #expect(model.isRestActive)
        #expect(model.remainingRestSeconds == 60)
        #expect(model.currentSetIndex == 1)

        // Starting the next hold cancels active rest and respects disabled sound preference.
        preferences.isTimerSoundEnabled = false
        model.startHoldTimer()
        #expect(!model.isRestActive)
        time.advance(seconds: 33)
        model.synchronizeRest()
        #expect(model.holdTargetCueCount == 2)
        #expect(cues == 1)

        model.stopHoldTimer()
        let secondSetID = WorkoutSetID(itemID: workout.items[0].id, index: 1)
        #expect(model.row(secondSetID).isDone)
        #expect(model.row(secondSetID).reps == 30)
        #expect(model.allSetsCompleted)
        #expect(model.buildSessionItems().first?.setReps == [35, 30])
        model.cleanup()
    }

    @Test func navigationAndEditingTransitionsCancelActiveHoldTimerAndSetDefaults() async {
        let time = ManualWorkoutTimeSource()
        let workout = WorkoutSnapshot(
            name: "Mixed",
            items: [
                WorkoutItemSnapshot(
                    order: 0,
                    sets: 2,
                    targetReps: 30,
                    restSeconds: 45,
                    exercise: ExerciseSnapshot(name: "Plank", primaryMuscle: "Core")
                ),
                WorkoutItemSnapshot(
                    order: 1,
                    sets: 2,
                    targetReps: 12,
                    restSeconds: 45,
                    exercise: ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest")
                ),
            ]
        )
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(workouts: workouts, sessions: MockSessionRepository(), workoutId: workout.id, time: time)

        await model.load()
        model.beginSession()

        model.startHoldTimer()
        #expect(model.isHoldTimerActive)
        model.showExercise(workout.items[1].id)
        #expect(!model.isHoldTimerActive)

        model.showExercise(workout.items[0].id)
        model.startHoldTimer()
        model.showList()
        #expect(!model.isHoldTimerActive)

        model.showExercise(workout.items[0].id)
        model.startHoldTimer()
        model.removeSet(WorkoutSetID(itemID: workout.items[0].id, index: 1))
        #expect(!model.isHoldTimerActive)

        let addedTimed = model.addExercise(ExerciseSnapshot(name: "Wall Sit", primaryMuscle: "Quads"))
        #expect(addedTimed?.targetReps == ExerciseMeasurement.defaultHoldSeconds)

        if let addedID = addedTimed?.id {
            model.replaceExercise(addedID, with: ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads"))
            #expect(model.items.first(where: { $0.id == addedID })?.targetReps == ExerciseMeasurement.defaultReps)
        }
        model.cleanup()
    }

    @Test func steppingHoldTargetIsIndependentOfSetRowsPersistsAcrossSetsAndRecovery() async throws {
        let time = ManualWorkoutTimeSource()
        let activeRepo = MockActiveWorkoutRepository()
        let workout = makeWorkout(exerciseName: "Plank", sets: 2, targetReps: 10, restSeconds: 30)
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        var cues = 0
        let alerts = WorkoutRestAlerts(time: time, isEnabled: { true }, playCue: { cues += 1 })
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                restAlerts: alerts,
                activeWorkouts: activeRepo
            )
        )

        await model.load()
        model.beginSession()
        #expect(model.holdTimerTargetSeconds == 10)

        // Editing a set's numeric field must not alter the hold timer target.
        model.enterReps("99")
        #expect(model.holdTimerTargetSeconds == 10)

        model.stepHoldTarget(increasing: true)
        #expect(model.holdTimerTargetSeconds == 15)
        await model.checkpointTask?.value
        let saved = try #require(activeRepo.snapshot)

        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            recovery: saved,
            integrations: ActiveWorkoutIntegrations(
                restAlerts: alerts,
                activeWorkouts: activeRepo
            )
        )
        await restored.load()
        #expect(restored.holdTimerTargetSeconds == 15)

        // Complete set 1; override still applies to set 2.
        restored.startHoldTimer()
        time.advance(seconds: 18)
        restored.synchronizeRest()
        #expect(restored.holdTargetCueCount == 1)
        #expect(cues == 1)
        restored.stopHoldTimer()
        #expect(restored.currentSetIndex == 1)
        #expect(restored.holdTimerTargetSeconds == 15)

        // Stepping down to 0 switches to max hold (no cue, cannot step below 0).
        restored.stepHoldTarget(increasing: false)
        restored.stepHoldTarget(increasing: false)
        restored.stepHoldTarget(increasing: false)
        #expect(restored.holdTimerTargetSeconds == 0)
        #expect(!restored.canDecreaseHoldTarget)

        restored.startHoldTimer()
        time.advance(seconds: 63)
        restored.synchronizeRest()
        #expect(restored.holdTargetCueCount == 1)
        #expect(cues == 1)
        restored.cancelHoldTimer()

        // Replacing an uncompleted timed exercise clears its target override.
        if let added = restored.addExercise(ExerciseSnapshot(name: "Wall Sit", primaryMuscle: "Quads")) {
            restored.showExercise(added.id)
            restored.stepHoldTarget(increasing: true)
            #expect(restored.holdTimerTargetSeconds == 35)
            restored.replaceExercise(added.id, with: ExerciseSnapshot(name: "Side Plank", primaryMuscle: "Core"))
            #expect(restored.holdTimerTargetSeconds == ExerciseMeasurement.defaultHoldSeconds)
        }
        restored.cleanup()
    }
}
