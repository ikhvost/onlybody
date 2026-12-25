import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutSetRemovalTests {
    @Test(arguments: [0, 1, 3])
    func removingAnyDraftPreservesHistoryDefaultsIdentityAndRecovery(index: Int) async throws {
        let workouts = MockWorkoutRepository()
        let sessions = MockSessionRepository()
        let recovery = MockActiveWorkoutRepository()
        let exercise = ExerciseSnapshot(name: "A")
        let item = WorkoutItemSnapshot(sets: 4, exercise: exercise)
        let workout = WorkoutSnapshot(items: [item])
        workouts.stubbedWorkouts = [workout]
        sessions.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(
            exerciseName: "A", setReps: [5, 6, 7, 8], setWeightsKg: [10, 20, 30, 40])])]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            integrations: ActiveWorkoutIntegrations(activeWorkouts: recovery)
        )
        await model.load()
        model.beginSession()
        defer { model.cleanup() }
        let ids = (0..<4).map { WorkoutSetID(itemID: item.id, index: $0) }
        let originalPresentations = model.setPresentations
        let identities = ids.map { model.setPresentation($0).id }
        model.toggleSet(ids[2])
        model.removeSet(ids[index])
        #expect(originalPresentations.map(\.id) == identities)
        var expectedReps = [5, 6, 7, 8]
        var expectedWeights = [10.0, 20, 30, 40]
        var expectedIdentities = identities
        expectedReps.remove(at: index)
        expectedWeights.remove(at: index)
        expectedIdentities.remove(at: index)
        for position in 0..<3 {
            #expect(model.row(ids[position]).reps == expectedReps[position])
            #expect(model.row(ids[position]).weightKg == expectedWeights[position])
            #expect(model.setPresentation(ids[position]).id == expectedIdentities[position])
        }
        #expect(model.completedSetCount == 1)
        let added = try #require(model.addSet())
        #expect(!identities.contains(model.setPresentation(added).id))
        #expect(model.row(added).reps == expectedReps.last)
        await model.checkpointTask?.value
        let snapshot = try #require(recovery.snapshot)
        let restored = ActiveWorkoutViewModel(workouts: workouts, sessions: sessions, workoutId: workout.id, recovery: snapshot)
        await restored.load()
        defer { restored.cleanup() }
        for position in 0..<3 {
            #expect(restored.row(ids[position]).reps == expectedReps[position])
            #expect(restored.row(ids[position]).weightKg == expectedWeights[position])
        }
        #expect(restored.completedSetCount == 1)
        #expect(workouts.savedWorkouts.isEmpty)
    }

    @Test func shiftingCompletedRestOriginPreservesDeadlineAndUncheckingCancelsRest() async {
        let workouts = MockWorkoutRepository()
        let item = WorkoutItemSnapshot(sets: 4, restSeconds: 60)
        let workout = WorkoutSnapshot(items: [item])
        workouts.stubbedWorkouts = [workout]
        let time = ManualWorkoutTimeSource()
        let model = ActiveWorkoutViewModel(workouts: workouts, sessions: MockSessionRepository(), workoutId: workout.id, time: time)
        await model.load()
        model.beginSession()
        defer { model.cleanup() }
        let ids = (0..<4).map { WorkoutSetID(itemID: item.id, index: $0) }
        model.enterReps("9", for: ids[2])
        model.toggleSet(ids[2])
        let deadline = model.restTimer.deadline
        model.beginNumberEditing(.reps(ids[3]))
        model.enterReps("", for: ids[3])
        model.enterWeight("-", for: ids[1])
        model.removeSet(ids[0])
        #expect(model.restTimer.deadline == deadline)
        #expect(model.row(ids[0]).invalidWeight)
        #expect(model.row(ids[1]).isDone && model.row(ids[1]).reps == 9)
        #expect(!model.row(ids[2]).invalidReps)
        model.endNumberEditing(.reps(ids[3])) // A late focus callback must not overwrite a shifted row.
        model.removeSet(ids[0])
        #expect(!model.hasInvalidNumbers)
        model.toggleSet(ids[0])
        #expect(!model.isRestActive)
        #expect(model.completedSetCount == 0)
    }

    @Test func removingFromHugePlanKeepsRepeatedHistoryTailAndStableIdentity() async {
        let workouts = MockWorkoutRepository()
        let sessions = MockSessionRepository()
        let item = WorkoutItemSnapshot(sets: Int.max, exercise: ExerciseSnapshot(name: "A"))
        let workout = WorkoutSnapshot(items: [item])
        workouts.stubbedWorkouts = [workout]
        sessions.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(exerciseName: "A", setReps: [5, 8])])]
        let model = ActiveWorkoutViewModel(workouts: workouts, sessions: sessions, workoutId: workout.id)
        await model.load()
        model.beginSession()
        defer { model.cleanup() }
        let first = WorkoutSetID(itemID: item.id, index: 0)
        let lastIdentity = model.setPresentation(model.lastSetID).id
        model.removeSet(first)
        #expect(model.row(first).reps == 8)
        #expect(model.setPresentation(model.lastSetID).id == lastIdentity)
        model.addSet()
        #expect(model.currentSetsTotal == Int.max)
        #expect(model.setPresentation(model.lastSetID).id != lastIdentity)
        #expect(model.row(model.lastSetID).reps == 8)
    }

    @Test func removingFirstSetInSmartSessionPreservesRemainingWeightsAndTargetRepsAcrossRecovery() async throws {
        let workouts = MockWorkoutRepository()
        let sessions = MockSessionRepository()
        let recovery = MockActiveWorkoutRepository()
        let exercise = ExerciseSnapshot(name: "A")
        let item = WorkoutItemSnapshot(sets: 4, targetReps: 12, exercise: exercise)
        let settings = SmartWorkoutSettings(configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"]))
        let reviewed = WorkoutSnapshot(name: "Smart", smartSettings: settings, items: [item])
        sessions.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(
            exerciseName: "A", setReps: [5, 6, 7, 8], setWeightsKg: [10, 20, 30, 40])])]
        let model = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: reviewed.id,
            time: ManualWorkoutTimeSource(),
            reviewedWorkout: reviewed,
            integrations: ActiveWorkoutIntegrations(
                activeWorkouts: recovery
            )
        )
        await model.load()
        defer { model.cleanup() }
        let ids = (0..<4).map { WorkoutSetID(itemID: item.id, index: $0) }
        model.removeSet(ids[0])
        let expectedWeights = [20.0, 30, 40]
        for position in 0..<3 {
            #expect(model.row(ids[position]).reps == 12)
            #expect(model.row(ids[position]).weightKg == expectedWeights[position])
        }
        await model.checkpointTask?.value
        let snapshot = try #require(recovery.snapshot)
        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: reviewed.id,
            time: ManualWorkoutTimeSource(),
            recovery: snapshot
        )
        await restored.load()
        defer { restored.cleanup() }
        for position in 0..<3 {
            #expect(restored.row(ids[position]).reps == 12)
            #expect(restored.row(ids[position]).weightKg == expectedWeights[position])
        }
    }
}
