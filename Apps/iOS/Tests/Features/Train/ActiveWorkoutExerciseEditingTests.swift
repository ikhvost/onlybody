import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutExerciseEditingTests {
    private func makeModel(
        sets: Int = 2,
        restSeconds: Int? = 60,
        twoExercises: Bool = false,
        smart: Bool = false,
        time: ManualWorkoutTimeSource = ManualWorkoutTimeSource(),
        activity: MockWorkoutLiveActivity? = nil,
        alerts: WorkoutRestAlerts? = nil,
        sessions: MockSessionRepository = MockSessionRepository(),
        recovery: MockActiveWorkoutRepository? = nil
    ) async -> (ActiveWorkoutViewModel, MockWorkoutRepository, MockSessionRepository) {
        let workouts = MockWorkoutRepository()
        let firstExercise = ExerciseSnapshot(name: "A", primaryMuscle: "Chest")
        var items = [
            WorkoutItemSnapshot(order: 0, sets: sets, targetReps: 12, restSeconds: restSeconds ?? 45, exercise: firstExercise)
        ]
        if twoExercises {
            let secondExercise = ExerciseSnapshot(name: "B", primaryMuscle: "Back")
            items.append(WorkoutItemSnapshot(order: 1, sets: sets, targetReps: 12, restSeconds: restSeconds ?? 45, exercise: secondExercise))
        }
        let settings = smart ? SmartWorkoutSettings(configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"])) : nil
        let workout = WorkoutSnapshot(
            name: "Exercise editing",
            restSeconds: restSeconds,
            smartSettings: settings,
            items: items
        )
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            time: time,
            reviewedWorkout: smart ? workout : nil,
            integrations: ActiveWorkoutIntegrations(
                restAlerts: alerts,
                liveActivity: activity,
                activeWorkouts: recovery
            )
        )
        await model.load()
        return (model, workouts, sessions)
    }

    @Test func preStartAddAndRemoveEditOnlySessionAndStartWithEditedList() async throws {
        let (model, workouts, _) = await makeModel(restSeconds: 75)
        defer { model.cleanup() }
        let original = workouts.stubbedWorkouts[0]
        let firstID = model.items[0].id
        #expect(!model.hasStarted)
        #expect(model.canAddExercise)
        #expect(!model.canRemoveExercise(firstID))

        let added = try #require(model.addExercise(ExerciseSnapshot(name: "B", primaryMuscle: "Back")))
        #expect(added.restSeconds == 75)
        #expect(model.items.map(\.id) == [firstID, added.id])
        #expect(model.canRemoveExercise(firstID))
        #expect(model.canRemoveExercise(added.id))
        #expect(!model.hasStarted)
        #expect(workouts.savedWorkouts.isEmpty && workouts.stubbedWorkouts[0] == original)

        model.removeExercise(firstID)
        #expect(model.items.map(\.id) == [added.id])
        #expect(model.items[0].order == 0)
        #expect(model.viewedItemID == added.id)
        #expect(!model.canRemoveExercise(added.id))

        model.beginSession()
        #expect(model.hasStarted)
        #expect(model.currentItemID == added.id)
        #expect(model.viewedItemID == added.id)
    }

    @Test(arguments: [false, true])
    func activeAdditionUsesDefaultRestHistoryOccurrencesMusclesAndNeverSavesTemplate(smart: Bool) async throws {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [
            SessionSnapshot(items: [
                SessionItemSnapshot(order: 0, exerciseName: "Pull-Ups", setReps: [7, 8], weightKg: 10, setWeightsKg: [10, 12]),
                SessionItemSnapshot(order: 1, exerciseName: "Pull-Ups", setReps: [5, 6], weightKg: 5, setWeightsKg: [5, 6])
            ])
        ]
        let (model, workouts, _) = await makeModel(restSeconds: 90, smart: smart, sessions: sessions)
        defer { model.cleanup() }
        if !smart { model.beginSession() }

        let added1 = try #require(model.addExercise(ExerciseSnapshot(name: "Pull-Ups", primaryMuscle: "Back", secondaryMuscles: ["Biceps"])))
        let added2 = try #require(model.addExercise(ExerciseSnapshot(name: "Pull-Ups", primaryMuscle: "Back")))

        #expect(added1.sets == 3 && added1.targetReps == 12 && added1.restSeconds == 90)
        #expect(added1.order == 1 && added2.order == 2)
        #expect(model.muscleSummary.higherVolume.contains("Back"))

        let key1 = WorkoutSetID(itemID: added1.id, index: 0)
        let key2 = WorkoutSetID(itemID: added2.id, index: 0)
        if smart {
            #expect(model.row(key1).reps == 12 && model.row(key1).weightKg == 10)
            #expect(model.row(key2).reps == 12 && model.row(key2).weightKg == 5)
        } else {
            #expect(model.row(key1).reps == 7 && model.row(key1).weightKg == 10)
            #expect(model.row(key2).reps == 5 && model.row(key2).weightKg == 5)
        }
        #expect(workouts.savedWorkouts.isEmpty && workouts.savedVariants.isEmpty)
    }

    @Test func addingExerciseWhenAllSetsCompletedReopensWorkoutAndUpdatesLiveActivity() async throws {
        let activity = MockWorkoutLiveActivity()
        let (model, _, _) = await makeModel(sets: 1, activity: activity)
        defer { model.cleanup() }
        model.beginSession()
        model.toggleSet(WorkoutSetID(itemID: model.items[0].id, index: 0))
        #expect(model.allSetsCompleted)
        #expect(model.currentItemID == nil)
        #expect(activity.states.last?.allSetsCompleted == true)

        let added = try #require(model.addExercise(ExerciseSnapshot(name: "Dips")))
        #expect(!model.allSetsCompleted)
        #expect(model.currentItemID == added.id)
        #expect(activity.states.last?.allSetsCompleted == false)
        #expect(activity.states.last?.exerciseName == "Dips")
        #expect(activity.states.last?.setNumber == 1)
        #expect(activity.states.last?.totalSets == 3)
    }

    @Test func removalGuardsAndTerminalStatesRejectInvalidEdits() async throws {
        let (model, _, _) = await makeModel(sets: 1, twoExercises: true)
        defer { model.cleanup() }
        model.beginSession()
        let firstID = model.items[0].id
        let secondID = model.items[1].id

        let firstSet = WorkoutSetID(itemID: firstID, index: 0)
        model.toggleSet(firstSet)
        #expect(!model.canRemoveExercise(firstID))
        model.removeExercise(firstID)
        #expect(model.items.count == 2)

        model.toggleSet(firstSet)
        #expect(model.canRemoveExercise(firstID))

        model.enterReps("", for: WorkoutSetID(itemID: secondID, index: 0))
        #expect(model.hasInvalidNumbers)
        #expect(!model.canAddExercise)
        #expect(model.addExercise(ExerciseSnapshot(name: "Blocked")) == nil)
        model.removeExercise(firstID)
        #expect(model.items.count == 2)

        model.enterReps("12", for: WorkoutSetID(itemID: secondID, index: 0))
        model.removeExercise(secondID)
        #expect(model.items.count == 1)
        #expect(!model.canRemoveExercise(firstID))
        model.removeExercise(firstID)
        #expect(model.items.count == 1)

        await model.endSession()
        #expect(!model.canAddExercise)
        #expect(model.addExercise(ExerciseSnapshot(name: "Ended")) == nil)

        let (discarded, _, _) = await makeModel(twoExercises: true)
        discarded.beginSession()
        #expect(await discarded.discardSession())
        #expect(!discarded.canAddExercise)
        #expect(!discarded.canRemoveExercise(discarded.items[0].id))
        #expect(discarded.addExercise(ExerciseSnapshot(name: "Discarded")) == nil)
        discarded.removeExercise(discarded.items[0].id)
        #expect(discarded.items.count == 2)
    }

    @Test func removingCurrentAndViewedExerciseAdvancesWrapsAndPurgesState() async {
        let activity = MockWorkoutLiveActivity()
        let (model, _, _) = await makeModel(sets: 1, twoExercises: true, activity: activity)
        defer { model.cleanup() }
        let third = model.addExercise(ExerciseSnapshot(name: "C"))!
        model.beginSession()

        let firstID = model.items[0].id
        let secondID = model.items[1].id
        model.showExercise(secondID)
        model.toggleSet(WorkoutSetID(itemID: secondID, index: 0))

        model.showExercise(firstID)
        model.enterWeight("25", for: WorkoutSetID(itemID: firstID, index: 0))
        #expect(model.showsWeight)
        model.removeExercise(firstID)

        #expect(model.items.map(\.id) == [secondID, third.id])
        #expect(model.items.map(\.order) == [0, 1])
        #expect(model.currentItemID == third.id)
        #expect(model.viewedItemID == third.id)
        #expect(!model.showsWeight)
        #expect(activity.states.last?.exerciseName == "C")
        #expect(activity.states.last?.setNumber == 1)
    }

    @Test func removingLastIncompleteExerciseCompletesQueueAndCancelsRest() async throws {
        let time = ManualWorkoutTimeSource()
        let activity = MockWorkoutLiveActivity()
        let notifications = MockWorkoutRestNotificationClient()
        let alerts = WorkoutRestAlerts(time: time, notifications: notifications, isEnabled: { true })
        let (model, _, _) = await makeModel(sets: 1, twoExercises: true, time: time, activity: activity, alerts: alerts)
        defer { model.cleanup() }
        model.beginSession()

        let firstID = model.items[0].id
        let secondID = model.items[1].id
        model.toggleSet(WorkoutSetID(itemID: firstID, index: 0))
        #expect(model.isRestActive)
        #expect(alerts.notificationID != nil)

        model.removeExercise(secondID)
        #expect(model.allSetsCompleted)
        #expect(model.currentItemID == nil)
        #expect(!model.isRestActive)
        #expect(alerts.notificationID == nil)
        #expect(notifications.pending.isEmpty)
        #expect(activity.states.last?.allSetsCompleted == true)
        #expect(activity.states.last?.restDeadline == nil)
    }

    @Test func checkpointRecoveryAndEndSessionPersistSessionOnlyChanges() async throws {
        let recovery = MockActiveWorkoutRepository()
        let (model, workouts, sessions) = await makeModel(sets: 1, restSeconds: 75, twoExercises: true, recovery: recovery)
        let original = workouts.stubbedWorkouts[0]
        model.beginSession()

        let firstID = model.items[0].id
        let secondID = model.items[1].id
        let added = try #require(model.addExercise(ExerciseSnapshot(name: "C")))
        model.removeExercise(secondID)
        model.toggleSet(WorkoutSetID(itemID: firstID, index: 0))
        await model.checkpointTask?.value
        let snapshot = try #require(recovery.snapshot)
        model.cleanup()

        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: original.id,
            recovery: snapshot,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: recovery
            )
        )
        await restored.load()
        defer { restored.cleanup() }
        #expect(restored.items.map(\.id) == [firstID, added.id])
        #expect(restored.completedCount(for: firstID) == 1)

        let addedLater = try #require(restored.addExercise(ExerciseSnapshot(name: "D")))
        #expect(addedLater.restSeconds == 75)
        restored.toggleSet(WorkoutSetID(itemID: added.id, index: 0))
        await restored.endSession()

        #expect(sessions.savedSessions.count == 1)
        let savedNames = sessions.savedSessions[0].items.map(\.exerciseName)
        #expect(savedNames == ["A", "C", "D"])
        #expect(workouts.savedWorkouts.isEmpty)
        #expect(workouts.stubbedWorkouts[0] == original)
    }
}
