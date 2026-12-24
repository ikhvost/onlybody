import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SettingsViewModelTests {
    @Test func selectingAnAppLanguageSavesOnlyChangesAndCanFollowTheSystemAgain() {
        var saved: [AppLanguage] = []
        let preferences = WorkoutPreferences(saveAppLanguage: { saved.append($0) })
        let model = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(model.appLanguage == .system)
        model.appLanguage = .ukrainian
        model.appLanguage = .ukrainian
        #expect(model.appLanguage == .ukrainian)
        model.appLanguage = .system
        #expect(preferences.appLanguage == .system)
        #expect(saved == [.ukrainian, .system])
    }

    @Test func changingWeightUnitPersistsOnceAndReopensWithTheSameSelection() {
        var saved: [WeightUnit] = []
        let preferences = WorkoutPreferences(saveWeightUnit: { saved.append($0) })
        let model = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(model.weightUnit == .kilograms)
        #expect(model.weightUnits == [.kilograms, .pounds])
        model.weightUnit = .pounds
        model.weightUnit = .pounds
        let reopened = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(reopened.weightUnit == .pounds)
        #expect(saved == [.pounds])
        reopened.weightUnit = .kilograms
        #expect(model.weightUnit == .kilograms)
        #expect(saved == [.pounds, .kilograms])
        #expect(preferences.isTimerSoundEnabled)
        #expect(!preferences.areWorkoutRemindersEnabled)
    }

    @Test func changingTimerSoundPersistsAndIsVisibleWhenSettingsReopen() {
        var savedValues: [Bool] = []
        let preferences = WorkoutPreferences(saveTimerSound: { savedValues.append($0) })
        let model = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(model.isTimerSoundEnabled)
        #expect(savedValues.isEmpty)
        model.isTimerSoundEnabled = false
        model.isTimerSoundEnabled = false
        let reopened = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(!reopened.isTimerSoundEnabled)
        #expect(savedValues == [false])
        reopened.isTimerSoundEnabled = true
        #expect(model.isTimerSoundEnabled)
        #expect(savedValues == [false, true])
    }

    @Test func changingKeepScreenAwakePersistsAndIsVisibleWhenSettingsReopen() {
        var savedValues: [Bool] = []
        let preferences = WorkoutPreferences(saveKeepScreenAwake: { savedValues.append($0) })
        let model = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(model.keepsScreenAwake)
        #expect(savedValues.isEmpty)
        model.keepsScreenAwake = false
        model.keepsScreenAwake = false
        let reopened = SettingsViewModel(appName: "Test", version: "1", preferences: preferences)
        #expect(!reopened.keepsScreenAwake)
        #expect(savedValues == [false])
        reopened.keepsScreenAwake = true
        #expect(model.keepsScreenAwake)
        #expect(savedValues == [false, true])
    }

    @Test func changingWeeklyStreakGoalPersistsAndReopensAndExportsIntoBackup() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        var savedGoals: [Int] = []
        let preferences = WorkoutPreferences(saveWeeklyStreakGoal: { savedGoals.append($0) })
        let backups = MockBackupRepository()
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.4.0",
            preferences: preferences,
            productBrand: .onlyBody,
            backups: backups,
            fileWriter: BackupFileWriter(baseDirectory: directory)
        )

        #expect(model.weeklyStreakGoal == 3)
        model.weeklyStreakGoal = 5
        model.weeklyStreakGoal = 5
        let reopened = SettingsViewModel(appName: "OnlyBody", version: "2.4.0", preferences: preferences)
        #expect(reopened.weeklyStreakGoal == 5)
        #expect(savedGoals == [5])

        await model.exportBackupJSON()
        let file = try #require(model.exportedFile)
        let decoded = try BackupCodec().decode(Data(contentsOf: file.url), expectedProduct: .onlyBody)
        #expect(decoded.settings.weeklyStreakGoal == 5)
    }

    @Test func exportBackupWritesJSONFileAndClearRemovesIt() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let writer = BackupFileWriter(baseDirectory: directory)
        let backups = MockBackupRepository()
        let workout = WorkoutSnapshot(id: UUID(), name: "Full Body")
        let session = SessionSnapshot(id: UUID(), date: Date(timeIntervalSince1970: 1_764_800_000), durationSeconds: 600, workoutName: "Full Body")
        backups.stubbedStore = BackupStoreSnapshot(workouts: [workout], sessions: [session], smartDailyVariants: [])

        let fixedDate = Date(timeIntervalSince1970: 1_764_889_000)
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))

        let preferences = WorkoutPreferences(keepsScreenAwake: false, weightUnit: .pounds, appLanguage: .english)
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.4.0",
            preferences: preferences,
            productBrand: .onlyBody,
            backups: backups,
            now: { fixedDate },
            calendar: utcCalendar,
            fileWriter: writer
        )

        await model.exportBackupJSON()
        let file = try #require(model.exportedFile)
        #expect(file.url.lastPathComponent == "OnlyBody-backup-2025-12-04.json")
        let decoded = try BackupCodec().decode(Data(contentsOf: file.url), expectedProduct: .onlyBody)
        #expect(decoded.workouts == [workout])
        #expect(decoded.sessions == [session])
        #expect(!decoded.settings.keepsScreenAwake)
        #expect(decoded.settings.weightUnit == .pounds)

        model.clearExportedFile()
        #expect(model.exportedFile == nil)
        #expect(!FileManager.default.fileExists(atPath: file.url.path()))
    }

    @Test func exportHistoryCSVSucceedsWithSessionsAndShowsErrorWhenEmpty() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let writer = BackupFileWriter(baseDirectory: directory)
        let backups = MockBackupRepository()
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.4.0",
            preferences: WorkoutPreferences(appLanguage: .english),
            productBrand: .onlyBody,
            backups: backups,
            fileWriter: writer
        )

        await model.exportHistoryCSV()
        #expect(model.exportedFile == nil)
        #expect(model.dataErrorMessage == Locale(identifier: "en").string(.uiNoHistoryToExport))

        model.dataErrorMessage = nil
        backups.stubbedStore.sessions = [
            SessionSnapshot(
                date: Date(timeIntervalSince1970: 1_764_800_000),
                durationSeconds: 300,
                workoutName: "Quick",
                items: [SessionItemSnapshot(order: 0, exerciseName: "Custom Move", setReps: [12])]
            )
        ]
        await model.exportHistoryCSV()
        let file = try #require(model.exportedFile)
        #expect(file.url.pathExtension == "csv")
        let csv = try #require(String(data: Data(contentsOf: file.url), encoding: .utf8))
        #expect(csv.contains("Custom Move,1,12,,"))
    }

    @Test func importConfirmReplacesStoreClearsCheckpointUpdatesPreferencesAndNotifies() async throws {
        let backups = MockBackupRepository()
        let existingWorkout = WorkoutSnapshot(id: UUID(), name: "Existing")
        backups.stubbedStore = BackupStoreSnapshot(workouts: [existingWorkout], sessions: [], smartDailyVariants: [])

        let activeWorkouts = MockActiveWorkoutRepository()
        activeWorkouts.snapshot = ActiveWorkoutSnapshot(
            sessionID: UUID(),
            workout: existingWorkout,
            startedAt: Date(timeIntervalSince1970: 1_700_000_000),
            showsExerciseList: false,
            rows: [:],
            previousPerformances: [:],
            previousOccurrence: [:],
            revealedWeightExercises: []
        )

        let preferences = WorkoutPreferences(
            isTimerSoundEnabled: true,
            areWorkoutRemindersEnabled: false,
            workoutReminderTime: WorkoutReminderTime(minutes: 13 * 60),
            weightUnit: .kilograms,
            appLanguage: .english
        )
        var didNotifyImport = false
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.4.0",
            preferences: preferences,
            productBrand: .onlyBody,
            backups: backups,
            activeWorkouts: activeWorkouts,
            onDataImported: { didNotifyImport = true }
        )

        let importedWorkout = WorkoutSnapshot(id: UUID(), name: "Restored")
        let importedSession = SessionSnapshot(id: UUID(), date: Date(timeIntervalSince1970: 1_764_800_000), durationSeconds: 900, workoutName: "Restored")
        let incomingBackup = AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: .onlyBody,
            appVersion: "2.4.0",
            exportedAt: Date(timeIntervalSince1970: 1_764_889_000),
            workouts: [importedWorkout],
            sessions: [importedSession],
            smartDailyVariants: [],
            settings: BackupSettings(
                isTimerSoundEnabled: false,
                keepsScreenAwake: false,
                areWorkoutRemindersEnabled: true,
                workoutReminderMinutes: 18 * 60 + 15,
                weightUnit: .pounds,
                appLanguage: .ukrainian,
                weeklyStreakGoal: 6
            )
        )
        let data = try BackupCodec().encode(incomingBackup)

        try model.prepareBackupImport(data: data)
        #expect(model.pendingImport?.workoutCount == 1)
        model.cancelImport()
        #expect(model.pendingImport == nil)
        #expect(backups.replacedStores.isEmpty)
        #expect(preferences.weightUnit == .kilograms)

        try model.prepareBackupImport(data: data)
        await model.confirmImport()

        #expect(model.pendingImport == nil)
        #expect(backups.replacedStores == [incomingBackup.storeSnapshot])
        #expect(activeWorkouts.snapshot == nil)
        #expect(didNotifyImport)
        #expect(model.importSuccessSummary == BackupImportSummary(workoutCount: 1, sessionCount: 1))
        #expect(!preferences.isTimerSoundEnabled)
        #expect(!preferences.keepsScreenAwake)
        #expect(preferences.areWorkoutRemindersEnabled)
        #expect(preferences.workoutReminderTime.minutes == 18 * 60 + 15)
        #expect(preferences.weightUnit == .pounds)
        #expect(preferences.appLanguage == .ukrainian)
        #expect(preferences.weeklyStreakGoal == 6)
    }

    @Test func invalidImportAndReplaceFailuresLeaveExistingStateIntactAndSurfaceLocalizedError() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let backups = MockBackupRepository()
        let preferences = WorkoutPreferences(weightUnit: .kilograms, appLanguage: .english)
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.4.0",
            preferences: preferences,
            productBrand: .onlyBody,
            backups: backups
        )

        let badURL = directory.appending(path: "bad.json")
        try Data("invalid".utf8).write(to: badURL)
        model.prepareBackupImport(from: badURL)
        #expect(model.pendingImport == nil)
        #expect(model.dataErrorMessage == Locale(identifier: "en").string(.uiBackupInvalidFile))

        let wrongProduct = AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: .onlyWeights,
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
        let wrongURL = directory.appending(path: "wrong.json")
        try BackupCodec().encode(wrongProduct).write(to: wrongURL)
        model.prepareBackupImport(from: wrongURL)
        #expect(model.dataErrorMessage == Locale(identifier: "en").string(.uiBackupWrongProduct("OnlyWeights")))

        let valid = AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: .onlyBody,
            appVersion: "2.4.0",
            exportedAt: Date(timeIntervalSince1970: 1_764_889_000),
            workouts: [WorkoutSnapshot(id: UUID(), name: "Imported")],
            sessions: [],
            smartDailyVariants: [],
            settings: BackupSettings(
                isTimerSoundEnabled: false,
                areWorkoutRemindersEnabled: true,
                workoutReminderMinutes: 18 * 60,
                weightUnit: .pounds,
                appLanguage: .french
            )
        )
        backups.shouldThrowReplace = true
        try model.prepareBackupImport(data: BackupCodec().encode(valid))
        await model.confirmImport()

        #expect(model.pendingImport == nil)
        #expect(model.importSuccessSummary == nil)
        #expect(model.dataErrorMessage == Locale(identifier: "en").string(.uiCouldNotImportBackup))
        #expect(preferences.weightUnit == .kilograms)
        #expect(preferences.appLanguage == .english)
    }

    @Test func appleHealthToggleRequestsPermissionAndHandlesDeniedAndUnavailableStates() async {
        let healthWorkouts = MockHealthWorkoutClient()
        healthWorkouts.status = .notDetermined
        healthWorkouts.statusAfterRequest = .authorized
        var savedValues: [Bool] = []
        let preferences = WorkoutPreferences(saveAppleHealthEnabled: { savedValues.append($0) })
        var settingsOpenCount = 0
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.7.0",
            preferences: preferences,
            healthWorkouts: healthWorkouts,
            openSystemSettings: { settingsOpenCount += 1 }
        )

        #expect(model.showsAppleHealth)
        #expect(!model.isAppleHealthEnabled)
        #expect(!model.showsAppleHealthSettings)

        await model.setAppleHealthEnabled(true)
        #expect(healthWorkouts.requestCount == 1)
        #expect(model.isAppleHealthEnabled)
        #expect(preferences.isAppleHealthEnabled)
        #expect(savedValues == [true])

        await model.setAppleHealthEnabled(false)
        #expect(healthWorkouts.requestCount == 1)
        #expect(!model.isAppleHealthEnabled)
        #expect(!preferences.isAppleHealthEnabled)
        #expect(savedValues == [true, false])

        healthWorkouts.status = .notDetermined
        healthWorkouts.statusAfterRequest = .denied
        await model.setAppleHealthEnabled(true)
        #expect(healthWorkouts.requestCount == 2)
        #expect(!model.isAppleHealthEnabled)
        #expect(model.showsAppleHealthSettings)

        await model.setAppleHealthEnabled(true)
        #expect(settingsOpenCount == 1)
        #expect(healthWorkouts.requestCount == 2)

        healthWorkouts.status = .authorized
        model.refreshAppleHealthStatus()
        #expect(model.isAppleHealthEnabled)
        #expect(!model.showsAppleHealthSettings)

        healthWorkouts.status = .denied
        model.refreshAppleHealthStatus()
        #expect(!model.isAppleHealthEnabled)
        #expect(!preferences.isAppleHealthEnabled)

        healthWorkouts.status = .notDetermined
        healthWorkouts.requestShouldThrow = true
        await model.setAppleHealthEnabled(true)
        #expect(!model.isAppleHealthEnabled)

        healthWorkouts.status = .unavailable
        model.refreshAppleHealthStatus()
        #expect(!model.showsAppleHealth)
    }

    @Test func backupImportReconcilesAppleHealthPreferenceAndProductConfigurationsMapActivityType() async throws {
        let backups = MockBackupRepository()
        let healthWorkouts = MockHealthWorkoutClient()
        healthWorkouts.status = .notDetermined
        let preferences = WorkoutPreferences()
        let model = SettingsViewModel(
            appName: "OnlyBody",
            version: "2.7.0",
            preferences: preferences,
            productBrand: .onlyBody,
            backups: backups,
            healthWorkouts: healthWorkouts
        )

        let incoming = AppBackup(
            schemaVersion: AppBackup.currentSchemaVersion,
            product: .onlyBody,
            appVersion: "2.7.0",
            exportedAt: Date(timeIntervalSince1970: 1_764_889_000),
            workouts: [],
            sessions: [],
            smartDailyVariants: [],
            settings: BackupSettings(
                isTimerSoundEnabled: true,
                isAppleHealthEnabled: true,
                areWorkoutRemindersEnabled: false,
                workoutReminderMinutes: WorkoutReminderTime.defaultMinutes,
                weightUnit: .kilograms,
                appLanguage: .system
            )
        )
        try model.prepareBackupImport(data: BackupCodec().encode(incoming))
        await model.confirmImport()

        #expect(!preferences.isAppleHealthEnabled)
        #expect(!model.isAppleHealthEnabled)
        #expect(AppConfiguration.onlyBody.healthActivityType == .functionalStrengthTraining)
        #expect(AppConfiguration.onlyWeights.healthActivityType == .traditionalStrengthTraining)
    }
}
