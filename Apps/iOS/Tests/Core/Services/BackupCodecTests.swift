import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct BackupCodecTests {
    @Test func roundTripPreservesWorkoutsSessionsVariantsAndSettings() throws {
        let exercise = ExerciseSnapshot(
            id: UUID(),
            name: "Standard Push-Ups",
            primaryMuscle: "Chest",
            secondaryMuscles: ["Triceps"],
            equipment: ["None"]
        )
        let smartSettings = SmartWorkoutSettings(
            revision: UUID(),
            configuration: SmartWorkoutConfiguration(
                targetMuscleGroups: ["Chest", "Triceps"],
                durationMinutes: 40,
                restSeconds: 75,
                equipmentMode: .confirmed,
                availableEquipment: ["None", "Pull-up Bar"],
                excludedLoads: [.jumping],
                excludedExercises: [],
                excludedRegions: [.wrist]
            ),
            mainExerciseNames: ["Standard Push-Ups"]
        )
        let workout = WorkoutSnapshot(
            id: UUID(),
            name: "Push Day",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: ["Chest"],
            scheduledDays: ["Mon", "Thu"],
            durationMinutes: 40,
            restSeconds: 75,
            smartSettings: smartSettings,
            items: [WorkoutItemSnapshot(id: UUID(), order: 0, sets: 3, targetReps: 12, restSeconds: 60, exercise: exercise)]
        )
        let variant = SmartDailyVariant(
            workoutID: workout.id,
            localDay: "2026-12-04",
            settingsRevision: smartSettings.revision,
            items: workout.items,
            estimatedSeconds: 1200,
            uncoveredNeeds: ["Core"],
            createdAt: Date(timeIntervalSince1970: 1_764_888_000),
            acceptedShortPlan: true
        )
        let session = SessionSnapshot(
            id: UUID(),
            date: Date(timeIntervalSince1970: 1_764_800_000),
            durationSeconds: 1845,
            workoutName: "Push Day",
            items: [
                SessionItemSnapshot(
                    id: UUID(),
                    order: 0,
                    exerciseName: "Standard Push-Ups",
                    plannedSets: 3,
                    plannedReps: 12,
                    setReps: [12, 11, 10],
                    weightKg: 10,
                    setWeightsKg: [0, 5, 10]
                )
            ]
        )
        let backup = AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: .onlyBody,
            appVersion: "2.4.0",
            exportedAt: Date(timeIntervalSince1970: 1_764_889_000),
            workouts: [workout],
            sessions: [session],
            smartDailyVariants: [variant],
            settings: BackupSettings(
                isTimerSoundEnabled: false,
                keepsScreenAwake: false,
                isAppleHealthEnabled: true,
                areWorkoutRemindersEnabled: true,
                workoutReminderMinutes: 19 * 60 + 30,
                weightUnit: .pounds,
                appLanguage: .ukrainian,
                weeklyStreakGoal: 4
            )
        )

        let codec = BackupCodec()
        let encoded = try codec.encode(backup)
        let text = try #require(String(data: encoded, encoding: .utf8))
        #expect(text.contains("2026-12-0"))

        let decoded = try codec.decode(encoded, expectedProduct: .onlyBody)
        #expect(decoded == backup)
    }

    @Test func decodeRejectsMalformedOversizedUnsupportedVersionWrongProductAndDuplicates() throws {
        let codec = BackupCodec()
        let base = sampleBackup(product: .onlyBody)
        let validData = try codec.encode(base)

        #expect(throws: BackupError.invalidFormat) {
            try codec.decode(Data("not json".utf8), expectedProduct: .onlyBody)
        }

        let oversized = Data(repeating: 0x20, count: BackupCodec.maxBackupBytes + 1)
        #expect(throws: BackupError.fileTooLarge) {
            try codec.decode(oversized, expectedProduct: .onlyBody)
        }

        var v0 = base
        v0.schemaVersion = 0
        let v0Data = try codec.encode(v0)
        #expect(throws: BackupError.unsupportedVersion(0)) {
            try codec.decode(v0Data, expectedProduct: .onlyBody)
        }

        var v2 = base
        v2.schemaVersion = 2
        let v2Data = try codec.encode(v2)
        #expect(throws: BackupError.unsupportedVersion(2)) {
            try codec.decode(v2Data, expectedProduct: .onlyBody)
        }

        #expect(throws: BackupError.wrongProduct(expected: .onlyWeights, actual: .onlyBody)) {
            try codec.decode(validData, expectedProduct: .onlyWeights)
        }

        var duplicateWorkouts = base
        let workout = WorkoutSnapshot(id: UUID(), name: "A")
        duplicateWorkouts.workouts = [workout, workout]
        let dupWorkoutData = try codec.encode(duplicateWorkouts)
        #expect(throws: BackupError.invalidFormat) {
            try codec.decode(dupWorkoutData, expectedProduct: .onlyBody)
        }

        var duplicateSessions = base
        let session = SessionSnapshot(id: UUID(), workoutName: "A")
        duplicateSessions.sessions = [session, session]
        let dupSessionData = try codec.encode(duplicateSessions)
        #expect(throws: BackupError.invalidFormat) {
            try codec.decode(dupSessionData, expectedProduct: .onlyBody)
        }
    }

    @Test func decodeFiltersOrphanVariantsAndNormalizesInvalidReminderMinutes() throws {
        let codec = BackupCodec()
        let workout = WorkoutSnapshot(id: UUID(), name: "Kept")
        let keptVariant = SmartDailyVariant(
            workoutID: workout.id,
            localDay: "2026-12-04",
            settingsRevision: UUID(),
            items: [],
            estimatedSeconds: 600,
            uncoveredNeeds: [],
            createdAt: Date(timeIntervalSince1970: 1_764_888_000)
        )
        let orphanVariant = SmartDailyVariant(
            workoutID: UUID(),
            localDay: "2026-12-04",
            settingsRevision: UUID(),
            items: [],
            estimatedSeconds: 600,
            uncoveredNeeds: [],
            createdAt: Date(timeIntervalSince1970: 1_764_888_000)
        )
        var backup = sampleBackup(product: .onlyWeights)
        backup.workouts = [workout]
        backup.smartDailyVariants = [keptVariant, orphanVariant]
        backup.settings.workoutReminderMinutes = 123

        let data = try codec.encode(backup)
        let decoded = try codec.decode(data, expectedProduct: .onlyWeights)
        #expect(decoded.smartDailyVariants == [keptVariant])
        #expect(decoded.settings.workoutReminderMinutes == WorkoutReminderTime.defaultMinutes)
    }

    @Test func decodeLegacySettingsWithoutKeepScreenAwakeDefaultsToTrue() throws {
        let legacyJSON = """
        {
          "appVersion": "2.4.0",
          "exportedAt": "2026-12-04T20:30:00Z",
          "product": "onlyBody",
          "schemaVersion": 1,
          "sessions": [],
          "settings": {
            "appLanguage": "en",
            "areWorkoutRemindersEnabled": false,
            "isTimerSoundEnabled": false,
            "weightUnit": "kg",
            "workoutReminderMinutes": 780
          },
          "smartDailyVariants": [],
          "workouts": []
        }
        """
        let decoded = try BackupCodec().decode(Data(legacyJSON.utf8), expectedProduct: .onlyBody)
        #expect(!decoded.settings.isTimerSoundEnabled)
        #expect(decoded.settings.keepsScreenAwake)
        #expect(!decoded.settings.isAppleHealthEnabled)
        #expect(decoded.settings.weeklyStreakGoal == 3)
    }

    @Test func decodeClampsOutOfRangeWeeklyStreakGoal() throws {
        let codec = BackupCodec()
        var low = sampleBackup(product: .onlyBody)
        low.settings.weeklyStreakGoal = 0
        let decodedLow = try codec.decode(try codec.encode(low), expectedProduct: .onlyBody)
        #expect(decodedLow.settings.weeklyStreakGoal == 1)

        var high = sampleBackup(product: .onlyBody)
        high.settings.weeklyStreakGoal = 12
        let decodedHigh = try codec.decode(try codec.encode(high), expectedProduct: .onlyBody)
        #expect(decodedHigh.settings.weeklyStreakGoal == 7)
    }

    private func sampleBackup(product: ProductBrand) -> AppBackup {
        AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: product,
            appVersion: "2.4.0",
            exportedAt: Date(timeIntervalSince1970: 1_764_889_000),
            workouts: [],
            sessions: [],
            smartDailyVariants: [],
            settings: BackupSettings(
                isTimerSoundEnabled: true,
                areWorkoutRemindersEnabled: false,
                workoutReminderMinutes: WorkoutReminderTime.defaultMinutes,
                weightUnit: .kilograms,
                appLanguage: .system
            )
        )
    }
}
