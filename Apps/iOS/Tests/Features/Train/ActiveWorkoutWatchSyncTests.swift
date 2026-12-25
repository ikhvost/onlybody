import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutWatchSyncTests {
    private func makeModel(
        items: [WorkoutItemSnapshot],
        time: ManualWorkoutTimeSource = ManualWorkoutTimeSource(),
        watchSync: MockWatchWorkoutSyncClient = MockWatchWorkoutSyncClient(),
        health: MockHealthWorkoutClient = MockHealthWorkoutClient(),
        notifications: MockWorkoutRestNotificationClient = MockWorkoutRestNotificationClient(),
        isHealthEnabled: Bool = true
    ) async -> (ActiveWorkoutViewModel, MockWatchWorkoutSyncClient, MockHealthWorkoutClient, MockWorkoutRestNotificationClient) {
        let workout = WorkoutSnapshot(name: "Strength", items: items)
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        let preferences = WorkoutPreferences(appLanguage: .english)
        preferences.isAppleHealthEnabled = isHealthEnabled
        let alerts = WorkoutRestAlerts(
            time: time,
            notifications: notifications,
            isEnabled: { true },
            shouldSuppressBackgroundAlert: { watchSync.isWatchSessionActive }
        )
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            preferences: preferences,
            integrations: ActiveWorkoutIntegrations(
                restAlerts: alerts,
                watchSync: watchSync,
                healthWorkouts: health,
                healthActivityType: .traditionalStrengthTraining,
                alwaysShowsWeight: true
            )
        )
        await model.load()
        return (model, watchSync, health, notifications)
    }

    @Test func beginSessionLaunchesWatchAndAppliesIdempotentWristCommands() async throws {
        let item = WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 8, restSeconds: 30, exercise: ExerciseSnapshot(name: "Bench Press"))
        let setID = WorkoutSetID(itemID: item.id, index: 0)
        let time = ManualWorkoutTimeSource()
        let (model, watchSync, _, _) = await makeModel(items: [item], time: time)

        #expect(watchSync.launchedActivityTypes.isEmpty)
        model.beginSession()
        #expect(watchSync.launchedActivityTypes == [.traditionalStrengthTraining])
        guard case .active(let initial)? = watchSync.publishedEnvelopes.last else {
            Issue.record("Expected active watch envelope on session start")
            return
        }
        #expect(initial.revision == 1)
        #expect(initial.setNumber == 1)
        #expect(initial.totalSets == 2)

        model.beginNumberEditing(.reps(setID))
        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: model.sessionID, kind: .updateReps(setID: setID, reps: 10)))
        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: model.sessionID, kind: .updateWeightKg(setID: setID, weightKg: 60)))
        #expect(model.row(setID).reps == 10)
        #expect(model.row(setID).weightKg == 60)
        #expect(model.row(setID).repsInput == nil)

        let completeCommand = WatchWorkoutCommand(sessionID: model.sessionID, kind: .setCompletion(setID: setID, isDone: true))
        watchSync.simulateCommand(completeCommand)
        watchSync.simulateCommand(completeCommand)
        #expect(model.row(setID).isDone)
        #expect(model.isRestActive)

        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: model.sessionID, kind: .extendRest(seconds: 15)))
        #expect(model.restTimer.deadline == time.now.addingTimeInterval(45))

        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: model.sessionID, kind: .skipRest))
        #expect(!model.isRestActive)

        await model.endSession()
        #expect(watchSync.publishedEnvelopes.last == .ended(sessionID: model.sessionID, discarded: false))
    }

    @Test func holdCommandsCompleteTimedExerciseWithoutClobberingState() async {
        let item = WorkoutItemSnapshot(order: 0, sets: 1, targetReps: 30, restSeconds: 30, exercise: ExerciseSnapshot(name: "Plank"))
        let setID = WorkoutSetID(itemID: item.id, index: 0)
        let (model, watchSync, _, _) = await makeModel(items: [item])

        model.beginSession()
        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: model.sessionID, kind: .startHold(setID: setID)))
        #expect(model.isHoldTimerActive)

        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: model.sessionID, kind: .stopHold(setID: setID, elapsedSeconds: 34)))
        #expect(!model.isHoldTimerActive)
        #expect(model.row(setID).isDone)
        #expect(model.row(setID).reps == 34)
    }

    @Test func watchRecordedHealthSessionPreventsDuplicateIphoneSave() async {
        let item = WorkoutItemSnapshot(order: 0, sets: 1, targetReps: 10, restSeconds: 30, exercise: ExerciseSnapshot(name: "Squat"))
        let setID = WorkoutSetID(itemID: item.id, index: 0)

        let (watchModel, watchSync, watchHealth, _) = await makeModel(items: [item])
        watchModel.beginSession()
        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: watchModel.sessionID, kind: .healthSessionActive(sessionID: watchModel.sessionID)))
        watchSync.simulateCommand(WatchWorkoutCommand(sessionID: watchModel.sessionID, kind: .setCompletion(setID: setID, isDone: true)))
        await watchModel.endSession()
        #expect(watchHealth.savedWorkouts.isEmpty)

        let (phoneOnlyModel, _, phoneHealth, _) = await makeModel(items: [item])
        phoneOnlyModel.beginSession()
        phoneOnlyModel.toggleSet(setID)
        await phoneOnlyModel.endSession()
        #expect(phoneHealth.savedWorkouts.count == 1)
    }

    @Test func activeWatchSuppressesBackgroundIphoneRestNotifications() async {
        let item = WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 10, restSeconds: 30, exercise: ExerciseSnapshot(name: "Row"))
        let setID = WorkoutSetID(itemID: item.id, index: 0)
        let (model, watchSync, _, notifications) = await makeModel(items: [item])

        watchSync.isWatchSessionActive = true
        model.beginSession()
        model.toggleSet(setID)
        for _ in 0..<20 { await Task.yield() }
        #expect(notifications.pending.isEmpty)
        #expect(model.restAlerts.notificationID == nil)
    }
}
