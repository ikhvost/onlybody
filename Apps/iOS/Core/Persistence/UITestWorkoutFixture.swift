#if DEBUG
import Foundation
import SwiftData

/// Seeds a manual workout only on the first launch of an explicitly isolated UI test store.
@MainActor
enum UITestWorkoutFixture {
    static func populateIfRequested(
        _ container: ModelContainer,
        isNewStore: Bool,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) throws {
        guard isNewStore,
              environment["ONLYBODY_UI_FIXTURE"] == "catalog",
              environment["ONLYBODY_UI_STORE"].flatMap(UUID.init(uuidString:)) != nil,
              let exerciseNames = environment["ONLYBODY_UI_WORKOUT_EXERCISES"] else { return }
        let names = exerciseNames.split(separator: "\n").map(String.init)
        guard !names.isEmpty,
              let sets = environment["ONLYBODY_UI_WORKOUT_SETS"].flatMap(Int.init), (1...20).contains(sets),
              let rest = environment["ONLYBODY_UI_WORKOUT_REST"].flatMap(Int.init), (0...600).contains(rest) else {
            throw AppStoreLocationError.invalidTestConfiguration
        }
        let context = ModelContext(container)
        context.autosaveEnabled = false
        guard try context.fetchCount(FetchDescriptor<Workout>()) == 0,
              try context.fetchCount(FetchDescriptor<Session>()) == 0 else { return }
        let catalog = try context.fetch(FetchDescriptor<Exercise>())
        let exercises = try names.map { name in
            guard let exercise = catalog.first(where: { $0.name == name }) else {
                throw PersistenceError.exerciseUnavailable
            }
            return exercise
        }
        let workout = Workout()
        workout.name = "E2E Workout"
        workout.mode = WorkoutMode.manual.rawValue
        workout.restSeconds = rest
        context.insert(workout)
        workout.items = exercises.enumerated().map { index, exercise in
            let item = WorkoutItem()
            item.order = index
            item.sets = sets
            item.targetReps = 12
            item.restSeconds = rest
            item.exercise = exercise
            item.workout = workout
            return item
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
#endif
