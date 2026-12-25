import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutRecoveryTests {
    @Test func relaunchRestoresDetachedProgressAndAbsoluteTimers() async throws {
        let time = ManualWorkoutTimeSource()
        let repository = MockActiveWorkoutRepository()
        let workouts = MockWorkoutRepository()
        let sessions = MockSessionRepository()
        let workout = WorkoutSnapshot(name: "Recovery", items: [WorkoutItemSnapshot(sets: 3, restSeconds: 90)])
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await model.load()
        model.beginSession()
        model.enterReps("8")
        model.enterWeight("12.5", locale: Locale(identifier: "en_US"))
        model.toggleSet(model.currentKey)
        model.addSet()
        await model.checkpointTask?.value
        let saved = try #require(repository.snapshot)
        model.cleanup()
        workouts.stubbedWorkouts = [] // Recovery must not depend on the original template.
        time.advance(seconds: 30)
        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            time: time,
            recovery: saved,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await restored.load()
        #expect(restored.hasStarted)
        #expect(restored.completedSetCount == 1)
        #expect(restored.items.first?.sets == 4)
        #expect(restored.row(WorkoutSetID(itemID: workout.items[0].id, index: 0)).weightKg == 12.5)
        #expect(restored.elapsedSeconds == 30)
        #expect(restored.remainingRestSeconds == 60)
        time.advance(seconds: 100)
        restored.synchronizeRest()
        #expect(!restored.isRestActive)
        #expect(restored.elapsedSeconds == 130)
        await restored.endSession()
        #expect(repository.snapshot == nil)
        #expect(sessions.savedSessions.count == 1)
        #expect(sessions.savedSessions.first?.durationSeconds == 130)
        restored.cleanup()
    }

    @Test func backgroundingPreservesTheOriginalValueOfTheFocusedField() async {
        let repository = MockActiveWorkoutRepository()
        let workouts = MockWorkoutRepository()
        let workout = WorkoutSnapshot(items: [WorkoutItemSnapshot(targetReps: 12)])
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await model.load()
        model.beginSession()
        let field = WorkoutSetField.reps(model.currentKey)
        model.beginNumberEditing(field)
        model.enterReps("9")
        model.suspend()
        await model.checkpointTask?.value
        #expect(repository.snapshot?.rows[model.currentKey]?.reps == 9)
        model.enterReps("")
        model.endNumberEditing(field)
        #expect(model.currentDisplayReps == 12)
        #expect(!model.hasInvalidNumbers)
        _ = await model.discardSession()
    }

    @Test func failedFinishRetainsOriginalIdentityAndEndTimeForRetry() async throws {
        let time = ManualWorkoutTimeSource()
        let repository = MockActiveWorkoutRepository()
        let workouts = MockWorkoutRepository()
        let sessions = MockSessionRepository()
        let workout = WorkoutSnapshot(items: [WorkoutItemSnapshot()])
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await model.load()
        model.beginSession()
        model.toggleSet(model.currentKey)
        time.advance(seconds: 20)
        sessions.shouldThrow = true
        await model.endSession()
        let snapshot = try #require(repository.snapshot)
        #expect(snapshot.finishedAt == time.now)
        sessions.shouldThrow = false
        time.advance(seconds: 300)
        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            time: time,
            recovery: snapshot,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await restored.load()
        #expect(restored.canClose)
        #expect(sessions.savedSessions.first?.id == snapshot.sessionID)
        #expect(sessions.savedSessions.first?.durationSeconds == 20)
        #expect(repository.snapshot == nil)
        restored.cleanup()
    }

    @Test func failedCheckpointAndDiscardAreVisibleAndRetryable() async throws {
        let repository = MockActiveWorkoutRepository()
        let workouts = MockWorkoutRepository()
        let workout = WorkoutSnapshot(items: [WorkoutItemSnapshot()])
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await model.load()
        repository.shouldThrow = true
        model.beginSession()
        await model.checkpointTask?.value
        #expect(model.recoveryErrorMessage != nil)
        #expect(await !model.discardSession())
        #expect(model.canEdit)
        repository.shouldThrow = false
        model.checkpoint()
        await model.checkpointTask?.value
        #expect(model.recoveryErrorMessage == nil)
        #expect(repository.snapshot != nil)
        #expect(await model.discardSession())
        #expect(repository.snapshot == nil)
    }

    @Test func fileRoundTripAndExpiredRestDoNotRestartCountdown() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "active.json")
        let repository = FileActiveWorkoutRepository(url: url)
        let time = ManualWorkoutTimeSource()
        let workouts = MockWorkoutRepository()
        let workout = WorkoutSnapshot(items: [WorkoutItemSnapshot(sets: 2, restSeconds: 10)])
        workouts.stubbedWorkouts = [workout]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await model.load()
        model.beginSession()
        model.toggleSet(model.currentKey)
        await model.checkpointTask?.value
        let snapshot = try #require(try await FileActiveWorkoutRepository(url: url).load())
        model.cleanup()
        time.advance(seconds: 30)
        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            recovery: snapshot,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: repository
            )
        )
        await restored.load()
        #expect(!restored.isRestActive)
        #expect(restored.completedSetCount == 1)
        #expect(await restored.discardSession())
        #expect(try await repository.load() == nil)
        try Data("broken".utf8).write(to: url)
        await #expect(throws: (any Error).self) { try await repository.load() }
        #expect(FileManager.default.fileExists(atPath: url.path()))
    }
}
