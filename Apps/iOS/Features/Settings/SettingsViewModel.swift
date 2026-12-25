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
    private let healthWorkouts: (any HealthWorkoutClient)?
    private let openSystemSettings: @MainActor () async -> Void
    private let backupCoordinator: SettingsBackupCoordinator
    private var restAlertsUnavailable = false
    private var appleHealthAuthorization: HealthWorkoutAuthorization = .notDetermined
    private var shouldEnableAppleHealthAfterSettings = false
    let weightUnits = WeightUnit.allCases
    let weeklyGoalOptions = Array(StreakCalculator.weeklyGoalRange)

    private(set) var isUpdatingAppleHealth = false

    // MARK: - Forwarded Backup State

    var isProcessingData: Bool { backupCoordinator.isProcessingData }
    var exportedFile: BackupExportFile? {
        get { backupCoordinator.exportedFile }
        set { backupCoordinator.exportedFile = newValue }
    }
    var pendingImport: PendingBackupImport? {
        get { backupCoordinator.pendingImport }
        set { backupCoordinator.pendingImport = newValue }
    }
    var importSuccessSummary: BackupImportSummary? {
        get { backupCoordinator.importSuccessSummary }
        set { backupCoordinator.importSuccessSummary = newValue }
    }
    var dataErrorMessage: String? {
        get { backupCoordinator.dataErrorMessage }
        set { backupCoordinator.dataErrorMessage = newValue }
    }

    // MARK: - Preferences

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
        self.healthWorkouts = healthWorkouts
        self.openSystemSettings = openSystemSettings
        self.backupCoordinator = SettingsBackupCoordinator(
            appName: appName,
            version: version,
            productBrand: productBrand,
            preferences: preferences,
            backups: backups,
            activeWorkouts: activeWorkouts,
            onDataImported: onDataImported,
            now: now,
            calendar: calendar,
            timeZone: timeZone,
            fileWriter: fileWriter
        )
        refreshAppleHealthStatus()
    }

    // MARK: - Notifications & Apple Health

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

    // MARK: - Backup & Export

    func exportBackupJSON() async { await backupCoordinator.exportBackupJSON() }
    func exportHistoryCSV() async { await backupCoordinator.exportHistoryCSV() }
    func clearExportedFile() { backupCoordinator.clearExportedFile() }
    func prepareBackupImport(from url: URL) { backupCoordinator.prepareBackupImport(from: url) }
    func prepareBackupImport(data: Data) throws { try backupCoordinator.prepareBackupImport(data: data) }
    func cancelImport() { backupCoordinator.cancelImport() }
    func confirmImport() async { await backupCoordinator.confirmImport { refreshAppleHealthStatus() } }
    func handleImportPickerFailure() { backupCoordinator.handleImportPickerFailure() }
    func pendingImportDateText(_ date: Date) -> String { backupCoordinator.pendingImportDateText(date) }
}
