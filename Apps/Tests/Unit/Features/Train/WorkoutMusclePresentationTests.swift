import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct WorkoutMusclePresentationTests {
    @Test func builderMapTracksManualPlanChanges() throws {
        let editor = SessionBuilderViewModel(workouts: MockWorkoutRepository(), exercises: MockExerciseRepository())
        #expect(!editor.muscleSummary.diagram.hasHighlightedRegions)
        let chest = ExerciseSnapshot(name: "Fixture chest", primaryMuscle: "Chest")
        let legs = ExerciseSnapshot(name: "Fixture legs", primaryMuscle: "Quads")
        editor.addMovement(chest)
        let first = try #require(editor.movements.first)
        editor.setSets(8, forMovement: first.id)
        editor.addMovement(legs)
        let last = try #require(editor.movements.last)
        editor.setSets(3, forMovement: last.id)
        #expect(editor.muscleSummary.higherVolume == ["Chest"])
        #expect(editor.muscleSummary.lowerVolume == ["Quads"])
        editor.setSets(4, forMovement: last.id)
        #expect(Set(editor.muscleSummary.higherVolume) == ["Chest", "Quads"])
        editor.removeMovement(first.id)
        #expect(editor.muscleSummary.higherVolume == ["Quads"])
        editor.replaceMovement(last.id, with: chest)
        #expect(editor.muscleSummary.higherVolume == ["Chest"])
    }

    @Test func activeMapUsesPlanAndIgnoresCompletion() async throws {
        let exercise = ExerciseSnapshot(name: "Fixture chest", primaryMuscle: "Chest", secondaryMuscles: ["Triceps"])
        let workout = WorkoutSnapshot(items: [WorkoutItemSnapshot(sets: 3, exercise: exercise)])
        let active = ActiveWorkoutViewModel(workouts: MockWorkoutRepository(), sessions: MockSessionRepository(),
            workoutId: workout.id, time: ManualWorkoutTimeSource(), reviewedWorkout: workout)
        await active.load()
        defer { active.cleanup() }
        let item = try #require(active.items.first)
        active.replaceExercise(item.id, with: ExerciseSnapshot(name: "Fixture back", primaryMuscle: "Back"))
        #expect(active.muscleSummary.higherVolume == ["Back"])
        let before = active.muscleSummary
        active.beginSession()
        active.markSetDone()
        #expect(active.muscleSummary == before)
        #expect(active.addSet() != nil)
        #expect(active.muscleSummary.ranked.first?.sets == 4)
    }
}
