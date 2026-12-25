import Foundation
import Observation

/// Coordinates JSON backup export/import, CSV history export, and user-facing backup state.
@MainActor
@Observable
final class SettingsBackupCoordinator {
    private let appName: String
    private let version: String
    private let productBrand: ProductBrand
    private let preferences: WorkoutPreferences
    private let backups: (any BackupRepository)?
    private let activeWorkouts: (any ActiveWorkoutRepository)?
    private let onDataImported: @MainActor () async -> Void
    private let now: () -> Date
    private let calendar: Calendar
    private let timeZone: TimeZone
    private let fileWriter: BackupFileWriter

    private(set) var isProcessingData = false
    var exportedFile: BackupExportFile?
    var pendingImport: PendingBackupImport?
    var importSuccessSummary: BackupImportSummary?
    var dataErrorMessage: String?

    init(
        appName: String,
        version: String,
        productBrand: ProductBrand,
        preferences: WorkoutPreferences,
        backups: (any BackupRepository)?,
        activeWorkouts: (any ActiveWorkoutRepository)?,
        onDataImported: @escaping @MainActor () async -> Void,
        now: @escaping () -> Date,
        calendar: Calendar,
        timeZone: TimeZone,
        fileWriter: BackupFileWriter
    ) {
        self.appName = appName
        self.version = version
        self.productBrand = productBrand
        self.preferences = preferences
        self.backups = backups
        self.activeWorkouts = activeWorkouts
        self.onDataImported = onDataImported
        self.now = now
        self.calendar = calendar
        self.timeZone = timeZone
        self.fileWriter = fileWriter
    }

    func exportBackupJSON() async {
        guard !isProcessingData else { return }
        guard let backups else {
            dataErrorMessage = currentLocale.string(.uiCouldNotExportBackup)
            return
        }
        isProcessingData = true
        defer { isProcessingData = false }
        dataErrorMessage = nil

        do {
            let store = try await backups.exportStore()
            let exportDate = now()
            let backup = AppBackup(
                schemaVersion: AppBackup.currentSchemaVersion,
                product: productBrand,
                appVersion: version,
                exportedAt: exportDate,
                workouts: store.workouts,
                sessions: store.sessions,
                smartDailyVariants: store.smartDailyVariants,
                settings: currentBackupSettings()
            )
            let data = try BackupCodec().encode(backup)
            let file = try fileWriter.writeBackup(
                data: data,
                productName: appName,
                date: exportDate,
                calendar: calendar
            )
            replaceExportedFile(with: file)
        } catch {
            dataErrorMessage = localizedErrorMessage(for: error, fallback: .uiCouldNotExportBackup)
        }
    }

    func exportHistoryCSV() async {
        guard !isProcessingData else { return }
        guard let backups else {
            dataErrorMessage = currentLocale.string(.uiCouldNotExportHistory)
            return
        }
        isProcessingData = true
        defer { isProcessingData = false }
        dataErrorMessage = nil

        do {
            let store = try await backups.exportStore()
            let data = try HistoryCSVExporter().export(
                sessions: store.sessions,
                weightUnit: preferences.weightUnit,
                locale: currentLocale,
                timeZone: timeZone
            )
            let file = try fileWriter.writeHistoryCSV(
                data: data,
                productName: appName,
                date: now(),
                calendar: calendar
            )
            replaceExportedFile(with: file)
        } catch {
            dataErrorMessage = localizedErrorMessage(for: error, fallback: .uiCouldNotExportHistory)
        }
    }

    func clearExportedFile() {
        guard let exportedFile else { return }
        self.exportedFile = nil
        fileWriter.remove(exportedFile)
    }

    func prepareBackupImport(from url: URL) {
        dataErrorMessage = nil
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let resourceValues = try url.resourceValues(forKeys: [.fileSizeKey])
            if let fileSize = resourceValues.fileSize, fileSize > BackupCodec.maxBackupBytes {
                throw BackupError.fileTooLarge
            }
            let data = try Data(contentsOf: url)
            try prepareBackupImport(data: data)
        } catch {
            dataErrorMessage = localizedErrorMessage(for: error, fallback: .uiCouldNotReadBackupFile)
        }
    }

    func prepareBackupImport(data: Data) throws {
        let backup = try BackupCodec().decode(data, expectedProduct: productBrand)
        pendingImport = PendingBackupImport(backup: backup)
    }

    func cancelImport() {
        pendingImport = nil
    }

    func confirmImport(afterApplySettings: () -> Void) async {
        guard !isProcessingData, let pendingImport else { return }
        guard let backups else {
            self.pendingImport = nil
            dataErrorMessage = currentLocale.string(.uiCouldNotImportBackup)
            return
        }
        isProcessingData = true
        defer { isProcessingData = false }
        dataErrorMessage = nil

        do {
            try await backups.replaceStore(with: pendingImport.backup.storeSnapshot)
            try? await activeWorkouts?.clear()
            applyImportedSettings(pendingImport.backup.settings)
            afterApplySettings()
            let summary = BackupImportSummary(
                workoutCount: pendingImport.workoutCount,
                sessionCount: pendingImport.sessionCount
            )
            self.pendingImport = nil
            await onDataImported()
            importSuccessSummary = summary
        } catch {
            self.pendingImport = nil
            dataErrorMessage = localizedErrorMessage(for: error, fallback: .uiCouldNotImportBackup)
        }
    }

    func handleImportPickerFailure() {
        dataErrorMessage = currentLocale.string(.uiCouldNotReadBackupFile)
    }

    func pendingImportDateText(_ date: Date) -> String {
        date.formatted(
            .dateTime.year().month(.abbreviated).day().hour().minute().locale(currentLocale)
        )
    }

    private var currentLocale: Locale {
        preferences.appLanguage.resolvedLocale
    }

    private func currentBackupSettings() -> BackupSettings {
        BackupSettings(
            isTimerSoundEnabled: preferences.isTimerSoundEnabled,
            keepsScreenAwake: preferences.keepsScreenAwake,
            isAppleHealthEnabled: preferences.isAppleHealthEnabled,
            areWorkoutRemindersEnabled: preferences.areWorkoutRemindersEnabled,
            workoutReminderMinutes: preferences.workoutReminderTime.minutes,
            weightUnit: preferences.weightUnit,
            appLanguage: preferences.appLanguage,
            weeklyStreakGoal: preferences.weeklyStreakGoal
        )
    }

    private func applyImportedSettings(_ settings: BackupSettings) {
        preferences.isTimerSoundEnabled = settings.isTimerSoundEnabled
        preferences.keepsScreenAwake = settings.keepsScreenAwake
        preferences.isAppleHealthEnabled = settings.isAppleHealthEnabled
        preferences.areWorkoutRemindersEnabled = settings.areWorkoutRemindersEnabled
        preferences.workoutReminderTime = WorkoutReminderTime(minutes: settings.workoutReminderMinutes)
        preferences.weightUnit = settings.weightUnit
        preferences.appLanguage = settings.appLanguage
        preferences.weeklyStreakGoal = StreakCalculator.clampedWeeklyGoal(settings.weeklyStreakGoal)
    }

    private func replaceExportedFile(with file: BackupExportFile) {
        if let existing = exportedFile {
            fileWriter.remove(existing)
        }
        exportedFile = file
    }

    private func localizedErrorMessage(for error: Error, fallback: LocalizedStringResource) -> String {
        let locale = currentLocale
        guard let backupError = error as? BackupError else {
            return locale.string(fallback)
        }
        switch backupError {
        case .invalidFormat:
            return locale.string(.uiBackupInvalidFile)
        case .fileTooLarge:
            return locale.string(.uiBackupFileTooLarge)
        case .unsupportedVersion:
            return locale.string(.uiBackupUnsupportedVersion)
        case .wrongProduct(_, let actual):
            let productTitle = actual == .onlyBody ? "OnlyBody" : "OnlyWeights"
            return locale.string(.uiBackupWrongProduct(productTitle))
        case .noHistoryToExport:
            return locale.string(.uiNoHistoryToExport)
        }
    }
}
