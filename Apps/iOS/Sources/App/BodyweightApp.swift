import SwiftData
import SwiftUI

@main
struct BodyweightApp: App {
    @Environment(\.scenePhase) private var scenePhase
    let configuration = AppConfiguration.current
    let container: ModelContainer?
    let exercises: any ExerciseRepository
    let workouts: any WorkoutRepository
    let sessions: any SessionRepository
    let smartVariants: any SmartDailyVariantRepository
    let activeWorkouts: any ActiveWorkoutRepository
    let backups: any BackupRepository
    let preferences: WorkoutPreferences
    let reminders: WorkoutReminderCoordinator
    let systemNotifications: SystemWorkoutNotificationClient?
    let restAlerts: WorkoutRestAlerts?
    let liveActivity: SystemWorkoutLiveActivity?
    let healthWorkouts: any HealthWorkoutClient
    let reviewPrompts: AppReviewCoordinator

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" || NativeDesignReviewRootView.isEnabled {
            activeWorkouts = PreviewActiveWorkoutRepository()
            container = nil
            exercises = PreviewExerciseRepository()
            workouts = PreviewWorkoutRepository()
            sessions = PreviewSessionRepository()
            smartVariants = PreviewSmartDailyVariantRepository()
            backups = PreviewBackupRepository()
            preferences = WorkoutPreferences()
            systemNotifications = nil
            restAlerts = nil
            liveActivity = nil
            healthWorkouts = PreviewHealthWorkoutClient()
            reminders = WorkoutReminderCoordinator(
                preferences: preferences, workouts: workouts, notifications: PreviewWorkoutNotificationClient()
            )
            reviewPrompts = AppReviewCoordinator(sessions: sessions, client: nil)
            return
        }
        #endif

        #if DEBUG
        let preferenceNamespace = ProcessInfo.processInfo.environment["ONLYBODY_UI_STORE"]
            .flatMap(UUID.init(uuidString:))?.uuidString
        #else
        let preferenceNamespace: String? = nil
        #endif
        preferences = WorkoutPreferencesStore(namespace: preferenceNamespace).makePreferences()

        do {
            let storeURL = try AppStoreLocation.url()
            activeWorkouts = FileActiveWorkoutRepository(url: storeURL.deletingLastPathComponent().appending(path: "active-workout.json"))
            guard let seedURL = Bundle.main.url(forResource: "default", withExtension: "store") else {
                throw PersistenceError.exerciseUnavailable
            }
            let catalog = try BundledExerciseCatalog.load(from: seedURL)

            let isNewStore = !FileManager.default.fileExists(atPath: storeURL.path())
            if isNewStore {
                try FileManager.default.copyItem(at: seedURL, to: storeURL)
            }

            let config = ModelConfiguration(url: storeURL)
            let storeContainer = try ModelContainer(
                for: Exercise.self, Workout.self, WorkoutItem.self, Session.self, SessionItem.self,
                SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self,
                configurations: config
            )
            #if DEBUG
            try UITestWorkoutFixture.populateIfRequested(storeContainer, isNewStore: isNewStore)
            try ScreenshotStoreFixture.populateIfRequested(storeContainer, product: configuration.displayName)
            #endif
            container = storeContainer
            exercises = SwiftDataExerciseRepository(context: ModelContext(storeContainer), catalog: catalog)
            workouts = SwiftDataWorkoutRepository(context: ModelContext(storeContainer), catalog: catalog)
            sessions = SwiftDataSessionRepository(context: ModelContext(storeContainer))
            smartVariants = SwiftDataSmartDailyVariantRepository(context: ModelContext(storeContainer))
            backups = SwiftDataBackupRepository(container: storeContainer, catalog: catalog)
            let preferences = preferences
            let system = SystemWorkoutNotificationClient(locale: { preferences.appLanguage.resolvedLocale })
            #if DEBUG
            let isolatedUITest = preferenceNamespace != nil
            let useReminderFixture = isolatedUITest && ProcessInfo.processInfo.environment["ONLYBODY_NOTIFICATION_FIXTURE"] == "authorized"
            let notificationClient: any WorkoutNotificationClient = useReminderFixture ? PreviewWorkoutNotificationClient() : system
            #else
            let isolatedUITest = false
            let notificationClient: any WorkoutNotificationClient = system
            #endif
            systemNotifications = isolatedUITest ? nil : system
            reminders = WorkoutReminderCoordinator(preferences: preferences, workouts: workouts, notifications: notificationClient)
            let cue = WorkoutCuePlayer()
            let alerts = WorkoutRestAlerts(
                notifications: systemNotifications,
                isEnabled: { preferences.isTimerSoundEnabled },
                isForeground: { UIApplication.shared.applicationState == .active },
                playCue: { cue.play() }, stopCue: { cue.stop() }
            )
            restAlerts = alerts
            system.restAlerts = alerts
            liveActivity = isolatedUITest ? nil : SystemWorkoutLiveActivity()
            healthWorkouts = Self.makeHealthWorkoutClient(isolatedUITest: isolatedUITest)
            reviewPrompts = Self.makeReviewCoordinator(
                sessions: sessions,
                namespace: preferenceNamespace,
                isolatedUITest: isolatedUITest
            )
            if let systemNotifications {
                Task { await systemNotifications.removeAbandonedRestAlerts() }
            }

        } catch {
            fatalError("ModelContainer failed: \(error)")
        }
    }

    private static func makeHealthWorkoutClient(isolatedUITest: Bool) -> any HealthWorkoutClient {
        #if DEBUG
        if isolatedUITest { return PreviewHealthWorkoutClient() }
        #endif
        return SystemHealthWorkoutClient()
    }

    private static func makeReviewCoordinator(
        sessions: any SessionRepository,
        namespace: String?,
        isolatedUITest: Bool
    ) -> AppReviewCoordinator {
        let reviewStore = AppReviewHistoryStore(namespace: namespace)
        let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        return AppReviewCoordinator(
            sessions: sessions,
            client: isolatedUITest ? nil : SystemAppReviewClient(),
            currentVersion: currentVersion,
            initialHistory: reviewStore.load(),
            saveHistory: { reviewStore.save($0) }
        )
    }

    var body: some Scene {
        let isLiveApp = container != nil
        WindowGroup {
            AppContentView(composition: AppComposition(
                configuration: configuration, exercises: exercises, workouts: workouts,
                sessions: sessions, preferences: preferences, reminders: reminders, smartVariants: smartVariants,
                restAlerts: restAlerts, restNotifications: systemNotifications, liveActivity: liveActivity,
                activeWorkouts: activeWorkouts, backups: backups, healthWorkouts: healthWorkouts,
                reviewPrompts: reviewPrompts,
                setIdleTimerDisabled: { if isLiveApp { UIApplication.shared.isIdleTimerDisabled = $0 } }
            ))
            .environment(\.locale, preferences.appLanguage.resolvedLocale)
            .task(id: preferences.appLanguage) { await reminders.refresh() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await reminders.refresh() } }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                Task { await reminders.refresh() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                Task { await reminders.refresh() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                restAlerts?.enterForeground()
            }
        }
    }
}
