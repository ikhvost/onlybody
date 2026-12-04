import Foundation
import SwiftData
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SwiftDataBackupRepositoryTests {
    private func container(url: URL) throws -> ModelContainer {
        try ModelContainer(
            for: Exercise.self, Workout.self, WorkoutItem.self,
            SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
            Session.self, SessionItem.self,
            configurations: ModelConfiguration(url: url)
        )
    }

    @Test func exportAndReplaceSynchronizeAllRepositoriesAcrossContexts() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appending(path: "backup-roundtrip.store")

        let modelContainer = try container(url: storeURL)
        let exercise = ExerciseSnapshot(id: UUID(), name: "Push-Ups", primaryMuscle: "Chest", equipment: ["None"])
        let exerciseRepo = SwiftDataExerciseRepository(context: ModelContext(modelContainer), catalog: [exercise])
        let workoutRepo = SwiftDataWorkoutRepository(context: ModelContext(modelContainer), catalog: [exercise])
        let sessionRepo = SwiftDataSessionRepository(context: ModelContext(modelContainer))
        let variantRepo = SwiftDataSmartDailyVariantRepository(context: ModelContext(modelContainer))
        let backupRepo = SwiftDataBackupRepository(container: modelContainer, catalog: [exercise])

        try await exerciseRepo.save(exercise)
        let oldWorkout = WorkoutSnapshot(id: UUID(), name: "Old Workout", items: [WorkoutItemSnapshot(exercise: exercise)])
        try await workoutRepo.save(oldWorkout)
        let oldSession = SessionSnapshot(id: UUID(), date: Date(timeIntervalSince1970: 100), durationSeconds: 600, workoutName: "Old Workout")
        try await sessionRepo.save(oldSession)

        let exported = try await backupRepo.exportStore()
        #expect(exported.workouts == [oldWorkout])
        #expect(exported.sessions == [oldSession])

        let smartSettings = SmartWorkoutSettings(
            revision: UUID(),
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"])
        )
        let sharedWorkoutID = oldWorkout.id
        let updatedSharedWorkout = WorkoutSnapshot(
            id: sharedWorkoutID,
            name: "Updated Smart",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: ["Chest"],
            scheduledDays: ["Mon"],
            durationMinutes: 30,
            restSeconds: 60,
            smartSettings: smartSettings,
            items: [WorkoutItemSnapshot(id: UUID(), order: 0, sets: 4, targetReps: 10, restSeconds: 60, exercise: exercise)]
        )
        let replacementVariant = SmartDailyVariant(
            workoutID: sharedWorkoutID,
            localDay: "2026-12-04",
            settingsRevision: smartSettings.revision,
            items: updatedSharedWorkout.items,
            estimatedSeconds: 900,
            uncoveredNeeds: [],
            createdAt: Date(timeIntervalSince1970: 500)
        )
        let replacementSession = SessionSnapshot(
            id: UUID(),
            date: Date(timeIntervalSince1970: 600),
            durationSeconds: 950,
            workoutName: "Updated Smart",
            items: [SessionItemSnapshot(order: 0, exerciseName: exercise.name, setReps: [10, 10], setWeightsKg: [0, 5])]
        )

        let replacement = BackupStoreSnapshot(
            workouts: [updatedSharedWorkout],
            sessions: [replacementSession],
            smartDailyVariants: [replacementVariant]
        )
        try await backupRepo.replaceStore(with: replacement)

        // Pre-existing repositories must see replaced records immediately without restarting the app.
        #expect(try await workoutRepo.allWorkouts() == [updatedSharedWorkout])
        #expect(try await sessionRepo.allSessions() == [replacementSession])
        #expect(try await variantRepo.variant(
            workoutID: sharedWorkoutID,
            localDay: "2026-12-04",
            settingsRevision: smartSettings.revision
        ) == replacementVariant)
    }

    @Test func freshInstallResolvesExercisesByNameAndKeepsSmartDailySavesConsistent() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let targetContainer = try container(url: directory.appending(path: "fresh-install.store"))
        let localExercise = ExerciseSnapshot(id: UUID(), name: "Air Squats", primaryMuscle: "Quads", equipment: ["None"])
        try await SwiftDataExerciseRepository(context: ModelContext(targetContainer), catalog: [localExercise]).save(localExercise)

        let remoteExerciseWithDifferentID = ExerciseSnapshot(
            id: UUID(),
            name: "Air Squats",
            primaryMuscle: "Quads",
            equipment: ["None"]
        )
        let customRemoteExercise = ExerciseSnapshot(
            id: UUID(),
            name: "Custom Balcony Dip",
            primaryMuscle: "Triceps",
            equipment: ["None"]
        )
        let settings = SmartWorkoutSettings(
            revision: UUID(),
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Quads"])
        )
        let workoutID = UUID()
        let item1 = WorkoutItemSnapshot(id: UUID(), order: 0, sets: 3, targetReps: 15, restSeconds: 60, exercise: remoteExerciseWithDifferentID)
        let item2 = WorkoutItemSnapshot(id: UUID(), order: 1, sets: 2, targetReps: 10, restSeconds: 45, exercise: customRemoteExercise)
        let importedWorkout = WorkoutSnapshot(
            id: workoutID,
            name: "Leg & Dip",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: ["Quads"],
            smartSettings: settings,
            items: [item1, item2]
        )
        let importedVariant = SmartDailyVariant(
            workoutID: workoutID,
            localDay: "2026-12-04",
            settingsRevision: settings.revision,
            items: [item1, item2],
            estimatedSeconds: 800,
            uncoveredNeeds: [],
            createdAt: Date(timeIntervalSince1970: 700)
        )

        let backupRepo = SwiftDataBackupRepository(container: targetContainer, catalog: [localExercise])
        try await backupRepo.replaceStore(with: BackupStoreSnapshot(
            workouts: [importedWorkout],
            sessions: [],
            smartDailyVariants: [importedVariant]
        ))

        let workoutRepo = SwiftDataWorkoutRepository(context: ModelContext(targetContainer), catalog: [localExercise])
        let variantRepo = SwiftDataSmartDailyVariantRepository(context: ModelContext(targetContainer))
        let restoredWorkout = try #require(try await workoutRepo.workout(by: workoutID))
        let restoredVariant = try #require(try await variantRepo.latestVariant(workoutID: workoutID))

        #expect(restoredWorkout.items.first?.exercise?.id == localExercise.id)
        #expect(restoredVariant.items == restoredWorkout.items)

        // Saving the restored Smart workout + daily variant back must satisfy consistency validation.
        try await workoutRepo.save(restoredWorkout, dailyVariant: restoredVariant)
    }
}
