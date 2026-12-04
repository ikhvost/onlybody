import Foundation
import SwiftData
import Testing
@testable import onlyweights

@MainActor
struct GymCatalogUpgradeTests {
    private let originalNames = [
        "Barbell Bench Press", "Incline Dumbbell Press", "Lat Pulldown", "Seated Cable Row",
        "Dumbbell Shoulder Press", "Dumbbell Lateral Raise", "Cable Face Pull", "Dumbbell Curl",
        "Cable Triceps Pushdown", "Barbell Back Squat", "Leg Press", "Barbell Romanian Deadlift",
        "Leg Extension", "Seated Leg Curl", "Standing Calf Raise", "Cable Crunch"
    ]

    private let previousCatalogNames = [
        "Barbell Bench Press", "Incline Dumbbell Press", "Lat Pulldown",
        "Seated Cable Row", "Dumbbell Shoulder Press", "Dumbbell Lateral Raise",
        "Cable Face Pull", "Dumbbell Curl", "Cable Triceps Pushdown",
        "Barbell Back Squat", "Leg Press", "Barbell Romanian Deadlift",
        "Leg Extension", "Seated Leg Curl", "Standing Calf Raise",
        "Cable Crunch", "Incline Barbell Bench Press", "Dumbbell Bench Press",
        "Dumbbell Fly", "Cable Chest Fly", "Machine Chest Press",
        "Pec Deck Fly", "Barbell Bent-Over Row", "One-Arm Dumbbell Row",
        "Chest-Supported Dumbbell Row", "Straight-Arm Cable Pulldown", "Weighted Pull-Ups",
        "Weighted Chin-Ups", "Barbell Overhead Press", "Arnold Press",
        "Cable Lateral Raise", "Dumbbell Reverse Fly", "Barbell Curl",
        "EZ-Bar Curl", "Hammer Curl", "Incline Dumbbell Curl",
        "Cable Curl", "Overhead Cable Triceps Extension", "EZ-Bar Skull Crusher",
        "Close-Grip Barbell Bench Press", "Weighted Dips", "Barbell Front Squat",
        "Barbell Deadlift", "Sumo Barbell Deadlift", "Dumbbell Goblet Squat",
        "Dumbbell Bulgarian Split Squat", "Dumbbell Reverse Lunge", "Dumbbell Walking Lunge",
        "Dumbbell Step-Up", "Dumbbell Romanian Deadlift", "Barbell Hip Thrust",
        "Hack Squat", "Lying Leg Curl", "Hip Abduction Machine",
        "Hip Adduction Machine", "Seated Calf Raise", "Hanging Knee Raise",
        "Hanging Leg Raise", "Ab Wheel Rollout", "Cable Woodchop",
        "Machine Row", "Barbell Upright Row"
    ]

    private let previous105CatalogNames = [
        "Barbell Bench Press", "Incline Dumbbell Press", "Lat Pulldown",
        "Seated Cable Row", "Dumbbell Shoulder Press", "Dumbbell Lateral Raise",
        "Cable Face Pull", "Dumbbell Curl", "Cable Triceps Pushdown",
        "Barbell Back Squat", "Leg Press", "Barbell Romanian Deadlift",
        "Leg Extension", "Seated Leg Curl", "Standing Calf Raise",
        "Cable Crunch", "Incline Barbell Bench Press", "Dumbbell Bench Press",
        "Dumbbell Fly", "Cable Chest Fly", "Machine Chest Press",
        "Pec Deck Fly", "Barbell Bent-Over Row", "One-Arm Dumbbell Row",
        "Chest-Supported Dumbbell Row", "Straight-Arm Cable Pulldown", "Weighted Pull-Ups",
        "Weighted Chin-Ups", "Barbell Overhead Press", "Arnold Press",
        "Cable Lateral Raise", "Dumbbell Reverse Fly", "Barbell Curl",
        "EZ-Bar Curl", "Hammer Curl", "Incline Dumbbell Curl",
        "Cable Curl", "Overhead Cable Triceps Extension", "EZ-Bar Skull Crusher",
        "Close-Grip Barbell Bench Press", "Weighted Dips", "Barbell Front Squat",
        "Barbell Deadlift", "Sumo Barbell Deadlift", "Dumbbell Goblet Squat",
        "Dumbbell Bulgarian Split Squat", "Dumbbell Reverse Lunge", "Dumbbell Walking Lunge",
        "Dumbbell Step-Up", "Dumbbell Romanian Deadlift", "Barbell Hip Thrust",
        "Hack Squat", "Lying Leg Curl", "Hip Abduction Machine",
        "Hip Adduction Machine", "Seated Calf Raise", "Hanging Knee Raise",
        "Hanging Leg Raise", "Ab Wheel Rollout", "Cable Woodchop",
        "Machine Row", "Barbell Upright Row",
        "Dumbbell Floor Press", "Decline Barbell Bench Press", "Incline Dumbbell Fly",
        "Low-to-High Cable Fly", "Smith Machine Incline Bench Press", "Neutral-Grip Lat Pulldown",
        "Single-Arm Cable Lat Pulldown", "Single-Arm Cable Row", "Landmine Row",
        "Machine-Assisted Pull-Ups", "Dumbbell Pullover", "Weighted 45-Degree Back Extension",
        "Machine Shoulder Press", "Half-Kneeling Landmine Press", "Reverse Pec Deck",
        "EZ-Bar Preacher Curl", "Concentration Curl", "Reverse EZ-Bar Curl",
        "Two-Hand Dumbbell Overhead Triceps Extension", "Machine-Assisted Dips", "Double-Dumbbell Front Squat",
        "Dumbbell Split Squat", "Dumbbell Lateral Lunge", "Smith Machine Squat",
        "Belt Squat", "Pendulum Squat", "Single-Leg Press",
        "Trap Bar Deadlift", "Single-Leg Dumbbell Romanian Deadlift", "Barbell Good Morning",
        "Cable Glute Kickback", "Dumbbell Hip Thrust", "Hip Thrust Machine",
        "Single-Leg Seated Leg Curl", "Glute-Ham Raise", "Leg Press Calf Raise",
        "Single-Leg Dumbbell Calf Raise", "Dumbbell Shrug", "Dumbbell Farmer Carry",
        "Pallof Press", "Weighted Crunch", "Captain Chair Knee Raise",
        "Dumbbell Suitcase Carry"
    ]

    @Test(arguments: [16, 60, 62, 105])
    func expandingLibraryPreservesStoredIDsWorkoutsAndHistoryAcrossReopen(originalCount: Int) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "default.store")
        let catalog = try TestCatalogCache.exercises()
        let storedNames: [String]
        switch originalCount {
        case 16:
            storedNames = originalNames
        case 60:
            storedNames = previousCatalogNames.filter { $0 != "Machine Row" && $0 != "Barbell Upright Row" }
        case 62:
            storedNames = previousCatalogNames
        default:
            storedNames = previous105CatalogNames
        }
        try #require(storedNames.count == originalCount)
        let original = try storedNames.map { name in
            var exercise = try #require(catalog.first { $0.name == name })
            exercise.id = UUID()
            if name == "Barbell Bench Press" { exercise.equipment = ["Barbell", "Flat Bench"] }
            return exercise
        }
        let bench = try #require(original.first { $0.name == "Barbell Bench Press" })
        let oldWorkout = WorkoutSnapshot(name: "Existing gym routine", items: [WorkoutItemSnapshot(exercise: bench)])
        let history = SessionSnapshot(
            date: Date(timeIntervalSince1970: 1_700_000_000), durationSeconds: 900, workoutName: oldWorkout.name,
            items: [SessionItemSnapshot(exerciseName: bench.name, setReps: [12, 10, 8], weightKg: 40, setWeightsKg: [30, 35, 40])]
        )
        try await createOriginalStore(at: url, exercises: original, workout: oldWorkout, history: history)

        let container = try openStore(at: url)
        let exercises = SwiftDataExerciseRepository(context: ModelContext(container), catalog: catalog)
        let merged = try await exercises.allExercises()
        #expect(merged.count == 184)
        for entry in original {
            #expect(merged.first { $0.name == entry.name }?.id == entry.id)
        }
        #expect(merged.first { $0.name == bench.name }?.equipment.contains("Squat Rack") == true)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<Exercise>()) == originalCount)
        let workouts = SwiftDataWorkoutRepository(context: ModelContext(container), catalog: catalog)
        let preserved = try #require(try await workouts.workout(by: oldWorkout.id))
        #expect(preserved.items.first?.id == oldWorkout.items.first?.id)
        #expect(preserved.items.first?.exercise?.id == bench.id)
        let addedName = originalCount == 105 ? "Kettlebell Swing" : (originalCount == 62 ? "Trap Bar Deadlift" : "Machine Row")
        let added = try #require(merged.first { $0.name == addedName })
        let newWorkout = WorkoutSnapshot(name: "New exercise routine", items: [WorkoutItemSnapshot(exercise: added)])
        try await workouts.save(newWorkout)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<Exercise>()) == originalCount + 1)

        let reopened = try openStore(at: url)
        let reopenedWorkouts = SwiftDataWorkoutRepository(context: ModelContext(reopened), catalog: catalog)
        #expect(try await reopenedWorkouts.workout(by: oldWorkout.id)?.items.first?.exercise?.id == bench.id)
        #expect(try await reopenedWorkouts.workout(by: newWorkout.id)?.items.first?.exercise?.id == added.id)
        let sessions = SwiftDataSessionRepository(context: ModelContext(reopened))
        #expect(try await sessions.allSessions() == [history])
        let reopenedExercises = SwiftDataExerciseRepository(context: ModelContext(reopened), catalog: catalog)
        let reopenedLibrary = try await reopenedExercises.allExercises()
        #expect(reopenedLibrary.count == 184)
        #expect(reopenedLibrary.first { $0.name == added.name }?.id == added.id)
        for entry in original {
            #expect(reopenedLibrary.first { $0.name == entry.name }?.id == entry.id)
        }
    }

    private func createOriginalStore(
        at url: URL, exercises: [ExerciseSnapshot], workout: WorkoutSnapshot, history: SessionSnapshot
    ) async throws {
        let container = try openStore(at: url)
        let repository = SwiftDataExerciseRepository(context: ModelContext(container))
        for exercise in exercises { try await repository.save(exercise) }
        try await SwiftDataWorkoutRepository(context: ModelContext(container)).save(workout)
        try await SwiftDataSessionRepository(context: ModelContext(container)).save(history)
    }

    private func openStore(at url: URL) throws -> ModelContainer {
        try ModelContainer(
            for: Exercise.self, Workout.self, WorkoutItem.self,
            SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self, Session.self, SessionItem.self,
            configurations: ModelConfiguration(url: url)
        )
    }
}
