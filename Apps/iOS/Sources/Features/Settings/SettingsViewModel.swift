import Foundation
import Observation

/// Product information, editable preferences, and backup/export actions for the shared settings screen.
@MainActor
@Observable
final class SettingsViewModel {
    let appName: String
    let version: String
    let appStoreReviewURL: URL?
    let privacyPolicyURL = URL(string: "https://onlybody.app/privacy/")
    let termsOfUseURL = URL(string: "https://onlybody.app/terms/")
    private let preferences: WorkoutPreferences
    private let restAlertAuthorization: @MainActor () async -> ReminderAuthorization
    private let openNotificationSettings: @MainActor () async -> Void
    private let productBrand: ProductBrand
    private let backups: (any BackupRepository)?
    private let activeWorkouts: (any ActiveWorkoutRepository)?
    private let healthWorkouts: (any HealthWorkoutClient)?
    private let openSystemSettings: @MainActor () async -> Void
    private let onDataImported: @MainActor () async -> Void
    private let now: () -> Date
    private let calendar: Calendar
    private let timeZone: TimeZone
    private let fileWriter: BackupFileWriter
    private var restAlertsUnavailable = false
    private var appleHealthAuthorization: HealthWorkoutAuthorization = .notDetermined
    private var shouldEnableAppleHealthAfterSettings = false
    let weightUnits = WeightUnit.allCases
    let weeklyGoalOptions = Array(StreakCalculator.weeklyGoalRange)

    private(set) var isProcessingData = false
    private(set) var isUpdatingAppleHealth = false
    var exportedFile: BackupExportFile?
    var pendingImport: PendingBackupImport?
    var importSuccessSummary: BackupImportSummary?
    var dataErrorMessage: String?

    var appLanguage: AppLanguage {
        get { preferences.appLanguage }
        set { preferences.appLanguage = newValue }
    }

    var feedbackURL: URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = "support@onlybody.app"
        components.queryItems = [URLQueryItem(name: "subject", value: "\(appName) feedback")]
        return components.url
    }

    var weightUnit: WeightUnit {
        get { preferences.weightUnit }
        set { preferences.weightUnit = newValue }
    }

    var weeklyStreakGoal: Int {
        get { preferences.weeklyStreakGoal }
        set { preferences.weeklyStreakGoal = newValue }
    }

    var isTimerSoundEnabled: Bool {
        get { preferences.isTimerSoundEnabled }
        set { preferences.isTimerSoundEnabled = newValue }
    }

    var keepsScreenAwake: Bool {
        get { preferences.keepsScreenAwake }
        set { preferences.keepsScreenAwake = newValue }
    }

    var showsAppleHealth: Bool { healthWorkouts != nil && appleHealthAuthorization != .unavailable }
    var isAppleHealthEnabled: Bool { preferences.isAppleHealthEnabled && appleHealthAuthorization == .authorized }
    var showsAppleHealthSettings: Bool { appleHealthAuthorization == .denied }

    var showsRestAlertSettings: Bool { isTimerSoundEnabled && restAlertsUnavailable }

    func refreshRestAlertStatus() async {
        restAlertsUnavailable = await restAlertAuthorization() == .denied
    }

    func showNotificationSettings() async { await openNotificationSettings() }

    func refreshAppleHealthStatus() {
        guard let healthWorkouts else {
            appleHealthAuthorization = .unavailable
            return
        }
        let status = healthWorkouts.authorizationStatus()
        appleHealthAuthorization = status
        if shouldEnableAppleHealthAfterSettings {
            shouldEnableAppleHealthAfterSettings = false
            preferences.isAppleHealthEnabled = (status == .authorized)
        } else if status != .authorized, preferences.isAppleHealthEnabled {
            preferences.isAppleHealthEnabled = false
        }
    }

    func setAppleHealthEnabled(_ enabled: Bool) async {
        guard !isUpdatingAppleHealth, let healthWorkouts else { return }
        guard enabled else {
            shouldEnableAppleHealthAfterSettings = false
            preferences.isAppleHealthEnabled = false
            return
        }

        isUpdatingAppleHealth = true
        defer { isUpdatingAppleHealth = false }

        let status = healthWorkouts.authorizationStatus()
        appleHealthAuthorization = status
        switch status {
        case .unavailable:
            preferences.isAppleHealthEnabled = false
        case .authorized:
            preferences.isAppleHealthEnabled = true
        case .denied:
            preferences.isAppleHealthEnabled = false
            await showSystemSettings()
        case .notDetermined:
            do {
                try await healthWorkouts.requestWriteAuthorization()
                let updated = healthWorkouts.authorizationStatus()
                appleHealthAuthorization = updated
                preferences.isAppleHealthEnabled = (updated == .authorized)
            } catch {
                appleHealthAuthorization = healthWorkouts.authorizationStatus()
                preferences.isAppleHealthEnabled = false
            }
        }
    }

    func showSystemSettings() async {
        shouldEnableAppleHealthAfterSettings = true
        await openSystemSettings()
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

    func confirmImport() async {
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

    init(
        appName: String,
        version: String,
        appStoreReviewURL: URL? = nil,
        preferences: WorkoutPreferences = WorkoutPreferences(),
        restAlertAuthorization: @escaping @MainActor () async -> ReminderAuthorization = { .notDetermined },
        openNotificationSettings: @escaping @MainActor () async -> Void = {},
        productBrand: ProductBrand = .onlyBody,
        backups: (any BackupRepository)? = nil,
        activeWorkouts: (any ActiveWorkoutRepository)? = nil,
        healthWorkouts: (any HealthWorkoutClient)? = nil,
        openSystemSettings: @escaping @MainActor () async -> Void = {},
        onDataImported: @escaping @MainActor () async -> Void = {},
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .autoupdatingCurrent,
        timeZone: TimeZone = .autoupdatingCurrent,
        fileWriter: BackupFileWriter = BackupFileWriter()
    ) {
        self.appName = appName
        self.version = version
        self.appStoreReviewURL = appStoreReviewURL
        self.preferences = preferences
        self.restAlertAuthorization = restAlertAuthorization
        self.openNotificationSettings = openNotificationSettings
        self.productBrand = productBrand
        self.backups = backups
        self.activeWorkouts = activeWorkouts
        self.healthWorkouts = healthWorkouts
        self.openSystemSettings = openSystemSettings
        self.onDataImported = onDataImported
        self.now = now
        self.calendar = calendar
        self.timeZone = timeZone
        self.fileWriter = fileWriter
        refreshAppleHealthStatus()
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
        refreshAppleHealthStatus()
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
