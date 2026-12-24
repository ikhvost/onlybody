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

    @Test func seededRandomBackupsRoundTripLosslessly() throws {
        let codec = BackupCodec()
        var rng = SeededRandomNumberGenerator(seed: 0xBA0C_0DEC)
        for iteration in 0..<25 {
            let backup = randomBackup(seedIndex: iteration, using: &rng)
            let encoded = try codec.encode(backup)
            let decoded = try codec.decode(encoded, expectedProduct: backup.product)
            #expect(decoded == backup)
        }
    }

    private func randomBackup(seedIndex: Int, using rng: inout SeededRandomNumberGenerator) -> AppBackup {
        let product: ProductBrand = Bool.random(using: &rng) ? .onlyBody : .onlyWeights
        let workoutCount = Int.random(in: 0...4, using: &rng)
        let workouts = (0..<workoutCount).map { randomWorkout(index: $0, using: &rng) }
        let sessionCount = Int.random(in: 0...5, using: &rng)
        let sessions = (0..<sessionCount).map { randomSession(index: $0, using: &rng) }
        let variants = randomVariants(for: workouts, using: &rng)
        let reminderMinutes = Bool.random(using: &rng)
            ? Int.random(in: 0...23, using: &rng) * 60 + (Bool.random(using: &rng) ? 0 : 30)
            : WorkoutReminderTime.defaultMinutes
        let language = AppLanguage.allCases[Int.random(in: 0..<AppLanguage.allCases.count, using: &rng)]
        let weightUnit = WeightUnit.allCases[Int.random(in: 0..<WeightUnit.allCases.count, using: &rng)]
        return AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: product,
            appVersion: "2.5.\(seedIndex)",
            exportedAt: Date(timeIntervalSince1970: Double(1_764_889_000 + seedIndex * 60)),
            workouts: workouts,
            sessions: sessions,
            smartDailyVariants: variants,
            settings: BackupSettings(
                isTimerSoundEnabled: Bool.random(using: &rng),
                keepsScreenAwake: Bool.random(using: &rng),
                isAppleHealthEnabled: Bool.random(using: &rng),
                areWorkoutRemindersEnabled: Bool.random(using: &rng),
                workoutReminderMinutes: reminderMinutes,
                weightUnit: weightUnit,
                appLanguage: language,
                weeklyStreakGoal: Int.random(in: 1...7, using: &rng)
            )
        )
    }

    private func randomWorkout(index: Int, using rng: inout SeededRandomNumberGenerator) -> WorkoutSnapshot {
        let isSmart = Bool.random(using: &rng)
        let exercise = ExerciseSnapshot(
            id: UUID(),
            name: "Move \(index)",
            primaryMuscle: ["Chest", "Back", "Quads", "Core"][Int.random(in: 0..<4, using: &rng)],
            secondaryMuscles: Bool.random(using: &rng) ? ["Triceps"] : [],
            equipment: Bool.random(using: &rng) ? ["None"] : ["Dumbbells", "Bench"]
        )
        let item = WorkoutItemSnapshot(
            id: UUID(), order: 0,
            sets: Int.random(in: 1...6, using: &rng),
            targetReps: Int.random(in: 5...20, using: &rng),
            restSeconds: Int.random(in: 30...120, using: &rng),
            exercise: Bool.random(using: &rng) ? exercise : nil
        )
        let regions = Set(SmartBodyRegion.allCases.filter { _ in Bool.random(using: &rng) })
        let loads = Set(ExerciseLoad.allCases.filter { _ in Bool.random(using: &rng) })
        let settings = isSmart ? SmartWorkoutSettings(
            revision: UUID(),
            configuration: SmartWorkoutConfiguration(
                targetMuscleGroups: ["Chest"],
                durationMinutes: [15, 30, 45, 60][Int.random(in: 0..<4, using: &rng)],
                restSeconds: [60, 75, 90][Int.random(in: 0..<3, using: &rng)],
                equipmentMode: Bool.random(using: &rng) ? .confirmed : .standardGym,
                availableEquipment: ["None", "Pull-up Bar"],
                excludedLoads: loads,
                excludedExercises: [],
                excludedRegions: regions
            ),
            mainExerciseNames: [exercise.name]
        ) : nil
        return WorkoutSnapshot(
            id: UUID(),
            name: "Workout \(index)",
            mode: isSmart ? WorkoutMode.smart.rawValue : WorkoutMode.manual.rawValue,
            targetMuscleGroups: ["Chest"],
            scheduledDays: Bool.random(using: &rng) ? ["Mon", "Thu"] : [],
            durationMinutes: Bool.random(using: &rng) ? Int.random(in: 15...60, using: &rng) : nil,
            restSeconds: Bool.random(using: &rng) ? Int.random(in: 30...120, using: &rng) : nil,
            smartSettings: settings,
            items: [item]
        )
    }

    private func randomSession(index: Int, using rng: inout SeededRandomNumberGenerator) -> SessionSnapshot {
        let repCount = Int.random(in: 1...4, using: &rng)
        let reps = (0..<repCount).map { _ in Int.random(in: 1...25, using: &rng) }
        let weights: [Double]? = Bool.random(using: &rng) ? (0..<repCount).map { _ in Double(Int.random(in: 0...40, using: &rng)) * 2.5 } : nil
        return SessionSnapshot(
            id: UUID(),
            date: Date(timeIntervalSince1970: Double(1_764_800_000 + index * 3_600)),
            durationSeconds: Int.random(in: 60...5_400, using: &rng),
            workoutName: "Session \(index)",
            items: [
                SessionItemSnapshot(
                    id: UUID(), order: 0, exerciseName: "Move \(index)",
                    plannedSets: repCount, plannedReps: 10, setReps: reps,
                    weightKg: weights?.last ?? 0, setWeightsKg: weights
                )
            ]
        )
    }

    private func randomVariants(for workouts: [WorkoutSnapshot], using rng: inout SeededRandomNumberGenerator) -> [SmartDailyVariant] {
        workouts.compactMap { workout in
            guard let settings = workout.smartSettings, Bool.random(using: &rng) else { return nil }
            let day = Int.random(in: 1...28, using: &rng)
            let dayText = day < 10 ? "0\(day)" : "\(day)"
            return SmartDailyVariant(
                workoutID: workout.id,
                localDay: "2026-12-\(dayText)",
                settingsRevision: settings.revision,
                items: workout.items,
                estimatedSeconds: Int.random(in: 300...3_600, using: &rng),
                uncoveredNeeds: Bool.random(using: &rng) ? ["Core"] : [],
                createdAt: Date(timeIntervalSince1970: 1_764_888_000),
                acceptedShortPlan: Bool.random(using: &rng)
            )
        }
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
