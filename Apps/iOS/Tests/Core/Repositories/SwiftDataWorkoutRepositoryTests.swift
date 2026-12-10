import SwiftData
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SwiftDataWorkoutRepositoryTests {
    @Test
    func saveAndFetchWorkouts() async throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Exercise.self,
            Workout.self, SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            WorkoutItem.self,
            configurations: configuration
        )
        let repository = SwiftDataWorkoutRepository(context: container.mainContext)

        var fullBody = WorkoutSnapshot()
        fullBody.name = "Full Body"
        fullBody.mode = WorkoutMode.smart.rawValue
        fullBody.scheduledDays = ["Mon", "Wed", "Fri"]
        fullBody.durationMinutes = 35
        fullBody.restSeconds = 90

        var upperBody = WorkoutSnapshot()
        upperBody.name = "Upper Body"
        upperBody.mode = WorkoutMode.manual.rawValue
        upperBody.scheduledDays = ["Tue", "Thu"]

        try await repository.save(fullBody)
        try await repository.save(upperBody)

        let all = try await repository.allWorkouts()
        #expect(all.map(\.name) == ["Full Body", "Upper Body"])
        #expect(all.first?.durationMinutes == 35)
        #expect(all.first?.restSeconds == 90)
        #expect(all.first { $0.name == "Full Body" }?.scheduledDays == ["Mon", "Wed", "Fri"])
    }

    @Test
    func saveWorkoutWithItems() async throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Exercise.self,
            Workout.self, SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            WorkoutItem.self,
            configurations: configuration
        )
        let workoutRepo = SwiftDataWorkoutRepository(context: container.mainContext)
        let exerciseRepo = SwiftDataExerciseRepository(context: container.mainContext)

        var pushUp = ExerciseSnapshot()
        pushUp.name = "Push-Ups"
        pushUp.primaryMuscle = "Chest"
        try await exerciseRepo.save(pushUp)

        var squat = ExerciseSnapshot()
        squat.name = "Squats"
        squat.primaryMuscle = "Quads"
        try await exerciseRepo.save(squat)

        var workout = WorkoutSnapshot()
        workout.name = "Full Body"

        var item1 = WorkoutItemSnapshot()
        item1.order = 0
        item1.sets = 3
        item1.targetReps = 12
        item1.exercise = pushUp

        var item2 = WorkoutItemSnapshot()
        item2.order = 1
        item2.sets = 4
        item2.targetReps = 15
        item2.exercise = squat

        workout.items = [item1, item2]
        try await workoutRepo.save(workout)

        let all = try await workoutRepo.allWorkouts()
        #expect(all.count == 1)

        let fetched = all[0]
        #expect(fetched.name == "Full Body")
        #expect(fetched.items.count == 2)

        let sorted = fetched.items.sorted { $0.order < $1.order }
        #expect(sorted[0].exercise?.name == "Push-Ups")
        #expect(sorted[1].exercise?.name == "Squats")
        #expect(sorted[0].sets == 3)
        #expect(sorted[1].targetReps == 15)
    }

    @Test
    func updateWorkout() async throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Exercise.self,
            Workout.self, SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            WorkoutItem.self,
            configurations: configuration
        )
        let repository = SwiftDataWorkoutRepository(context: container.mainContext)

        var workout = WorkoutSnapshot()
        workout.name = "Original"
        workout.mode = WorkoutMode.smart.rawValue
        try await repository.save(workout)

        workout.name = "Updated"
        workout.mode = WorkoutMode.manual.rawValue
        workout.scheduledDays = ["Sat"]
        try await repository.save(workout)

        let all = try await repository.allWorkouts()
        #expect(all.count == 1)
        #expect(all[0].name == "Updated")
        #expect(all[0].mode == WorkoutMode.manual.rawValue)
        #expect(all[0].scheduledDays == ["Sat"])
    }

    @Test
    func batchSavePersistsSharedExercisesAtomically() async throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Exercise.self,
            Workout.self, SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            WorkoutItem.self,
            configurations: configuration
        )
        let pushUps = ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest", equipment: ["None"])
        let squats = ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads", equipment: ["None"])
        let repository = SwiftDataWorkoutRepository(
            context: container.mainContext,
            catalog: [pushUps, squats]
        )

        let first = WorkoutSnapshot(
            name: "Day A",
            mode: WorkoutMode.manual.rawValue,
            scheduledDays: ["Mon"],
            restSeconds: 60,
            items: [
                WorkoutItemSnapshot(order: 0, sets: 3, targetReps: 12, restSeconds: 60, exercise: pushUps),
                WorkoutItemSnapshot(order: 1, sets: 3, targetReps: 15, restSeconds: 60, exercise: squats),
            ]
        )
        let second = WorkoutSnapshot(
            name: "Day B",
            mode: WorkoutMode.manual.rawValue,
            scheduledDays: ["Thu"],
            restSeconds: 60,
            items: [
                WorkoutItemSnapshot(order: 0, sets: 4, targetReps: 10, restSeconds: 60, exercise: pushUps),
            ]
        )

        try await repository.save([first, second])

        let saved = try await repository.allWorkouts()
        #expect(saved.map(\.name) == ["Day A", "Day B"])
        #expect(saved[0].items.map { $0.exercise?.name } == ["Standard Push-Ups", "Squats"])
        #expect(saved[1].items.map { $0.exercise?.name } == ["Standard Push-Ups"])
        let exerciseCount = try container.mainContext.fetchCount(FetchDescriptor<Exercise>())
        #expect(exerciseCount == 2)
    }

    @Test
    func batchSaveRollsBackAllWorkoutsOnFailure() async throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: Exercise.self,
            Workout.self, SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            WorkoutItem.self,
            configurations: configuration
        )
        let pushUps = ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest", equipment: ["None"])
        let missing = ExerciseSnapshot(name: "Missing Exercise", primaryMuscle: "Chest", equipment: ["None"])
        let repository = SwiftDataWorkoutRepository(
            context: container.mainContext,
            catalog: [pushUps]
        )

        let valid = WorkoutSnapshot(
            name: "Valid Workout",
            mode: WorkoutMode.manual.rawValue,
            items: [WorkoutItemSnapshot(order: 0, sets: 3, targetReps: 12, restSeconds: 60, exercise: pushUps)]
        )
        let invalid = WorkoutSnapshot(
            name: "Invalid Workout",
            mode: WorkoutMode.manual.rawValue,
            items: [WorkoutItemSnapshot(order: 0, sets: 3, targetReps: 12, restSeconds: 60, exercise: missing)]
        )

        await #expect(throws: PersistenceError.exerciseUnavailable) {
            try await repository.save([valid, invalid])
        }

        let remaining = try await repository.allWorkouts()
        #expect(remaining.isEmpty)
        let exerciseCount = try container.mainContext.fetchCount(FetchDescriptor<Exercise>())
        #expect(exerciseCount == 0)
    }

}
