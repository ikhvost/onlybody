import Foundation
import SwiftData
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct UITestWorkoutFixtureTests {
    private func container() throws -> ModelContainer {
        let store = try ModelContainer(
            for: Exercise.self, Workout.self, WorkoutItem.self, Session.self, SessionItem.self,
            SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(store)
        for name in ["First movement", "Second movement"] {
            let exercise = Exercise()
            exercise.name = name
            context.insert(exercise)
        }
        try context.save()
        return store
    }

    private func environment() -> [String: String] {
        ["ONLYBODY_UI_FIXTURE": "catalog", "ONLYBODY_UI_STORE": UUID().uuidString,
         "ONLYBODY_UI_WORKOUT_EXERCISES": "First movement\nSecond movement",
         "ONLYBODY_UI_WORKOUT_SETS": "3", "ONLYBODY_UI_WORKOUT_REST": "90"]
    }

    @Test func seedsOrderedCatalogExercisesWithoutHistory() async throws {
        let store = try container()
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: true, environment: environment())
        let repository = SwiftDataWorkoutRepository(context: ModelContext(store))
        let workouts = try await repository.allWorkouts()
        let workout = try #require(workouts.first)
        #expect(workouts.count == 1)
        #expect(workout.name == "E2E Workout")
        #expect(workout.mode == WorkoutMode.manual.rawValue)
        #expect(workout.scheduledDays.isEmpty)
        #expect(workout.restSeconds == 90)
        #expect(workout.items.map(\.exercise?.name) == ["First movement", "Second movement"])
        #expect(workout.items.map(\.order) == [0, 1])
        #expect(workout.items.allSatisfy { $0.sets == 3 && $0.targetReps == 12 && $0.restSeconds == 90 })
        #expect(try ModelContext(store).fetchCount(FetchDescriptor<Session>()) == 0)
        #expect(try ModelContext(store).fetchCount(FetchDescriptor<Exercise>()) == 2)
    }

    @Test func relaunchPreservesEditsAndDoesNotResurrectDeletedWorkouts() async throws {
        let store = try container()
        let settings = environment()
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: true, environment: settings)
        let repository = SwiftDataWorkoutRepository(context: ModelContext(store))
        var workout = try #require(try await repository.allWorkouts().first)
        workout.name = "Edited through repository"
        workout.items[0].targetReps = 8
        try await repository.save(workout)
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: false, environment: settings)
        #expect(try await repository.workout(by: workout.id) == workout)
        try await repository.delete(by: workout.id)
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: false, environment: settings)
        #expect(try await repository.allWorkouts().isEmpty)
    }

    @Test(arguments: ["ONLYBODY_UI_STORE", "ONLYBODY_UI_FIXTURE", "ONLYBODY_UI_WORKOUT_EXERCISES"])
    func requiresExplicitIsolatedFixture(missingKey: String) throws {
        let store = try container()
        var settings = environment()
        settings.removeValue(forKey: missingKey)
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: true, environment: settings)
        #expect(try ModelContext(store).fetchCount(FetchDescriptor<Workout>()) == 0)
        settings["ONLYBODY_UI_STORE"] = "not-a-uuid"
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: true, environment: settings)
        #expect(try ModelContext(store).fetchCount(FetchDescriptor<Workout>()) == 0)
    }

    @Test func missingExerciseFailsWithoutPartialWorkout() throws {
        let store = try container()
        var settings = environment()
        settings["ONLYBODY_UI_WORKOUT_EXERCISES"] = "First movement\nMissing movement"
        #expect(throws: PersistenceError.self) {
            try UITestWorkoutFixture.populateIfRequested(store, isNewStore: true, environment: settings)
        }
        #expect(try ModelContext(store).fetchCount(FetchDescriptor<Workout>()) == 0)
        #expect(try ModelContext(store).fetchCount(FetchDescriptor<WorkoutItem>()) == 0)
    }

    @Test func existingDataIsNeverReplaced() async throws {
        let store = try container()
        let repository = SwiftDataWorkoutRepository(context: ModelContext(store))
        let original = WorkoutSnapshot(name: "Existing workout")
        try await repository.save(original)
        try UITestWorkoutFixture.populateIfRequested(store, isNewStore: true, environment: environment())
        #expect(try await repository.allWorkouts() == [original])
    }
}
