import Foundation
import UIKit

/// The app-level factory is the only layer wiring repositories to screens.
@MainActor
struct AppComposition {
    let configuration: AppConfiguration
    let exercises: any ExerciseRepository
    let workouts: any WorkoutRepository
    let sessions: any SessionRepository
    let preferences: WorkoutPreferences
    let reminders: WorkoutReminderCoordinator
    let smartVariants: any SmartDailyVariantRepository
    var restAlerts: WorkoutRestAlerts?
    var restNotifications: (any WorkoutRestNotificationClient)?
    var liveActivity: (any WorkoutLiveActivity)?
    var watchSync: (any WatchWorkoutSyncClient)?
    var activeWorkouts: (any ActiveWorkoutRepository)?
    var backups: (any BackupRepository)?
    var healthWorkouts: (any HealthWorkoutClient)?
    var reviewPrompts: AppReviewCoordinator?
    var setIdleTimerDisabled: @MainActor (Bool) -> Void = { _ in }

    private var currentLocale: @MainActor () -> Locale {
        { [preferences] in preferences.appLanguage.resolvedLocale }
    }

    func overview(workoutID: UUID) -> WorkoutOverviewViewModel {
        WorkoutOverviewViewModel(workoutID: workoutID, workouts: workouts, locale: currentLocale)
    }

    func train() -> TrainViewModel {
        TrainViewModel(
            workouts: workouts,
            appName: configuration.displayName,
            exercises: exercises,
            activeWorkouts: activeWorkouts,
            onScheduleChanged: { await reminders.refresh() },
            locale: currentLocale
        )
    }
    func log() -> LogViewModel {
        LogViewModel(sessions: sessions, preferences: preferences, locale: currentLocale)
    }
    func sessionDetail(_ session: SessionSnapshot) -> SessionDetailViewModel {
        SessionDetailViewModel(
            session: session,
            sessions: sessions,
            preferences: preferences,
            healthWorkouts: healthWorkouts
        )
    }
    func sessionEditor(_ session: SessionSnapshot) -> SessionEditorViewModel {
        SessionEditorViewModel(
            session: session,
            sessions: sessions,
            exercises: exercises,
            preferences: preferences,
            alwaysShowsWeight: configuration.alwaysShowsWeight
        )
    }
    func library() -> LibraryViewModel { LibraryViewModel(exercises: exercises, locale: currentLocale) }
    func exerciseDeepLinkRouter() -> ExerciseDeepLinkRouter {
        ExerciseDeepLinkRouter(exercises: exercises, brand: configuration.brand)
    }
    func settings(onDataImported: @escaping @MainActor () async -> Void = {}) -> SettingsViewModel {
        SettingsViewModel(
            appName: configuration.displayName,
            version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—",
            appStoreReviewURL: configuration.appStoreReviewURL,
            preferences: preferences,
            restAlertAuthorization: { await restNotifications?.restAlertAuthorization() ?? .notDetermined },
            openNotificationSettings: {
                guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
                await UIApplication.shared.open(url)
            },
            productBrand: configuration.brand,
            backups: backups,
            activeWorkouts: activeWorkouts,
            healthWorkouts: healthWorkouts,
            openSystemSettings: {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                await UIApplication.shared.open(url)
            },
            onDataImported: {
                await reminders.refresh()
                await onDataImported()
            }
        )
    }
    func builder(workout: WorkoutSnapshot?, targets: [String], workoutID: UUID? = nil) -> SessionBuilderViewModel {
        SessionBuilderViewModel(
            workouts: workouts, exercises: exercises, workout: workout, targetMuscleGroups: targets, workoutID: workoutID,
            generator: SmartWorkoutGenerator(fallbackPolicy: configuration.workoutFallback),
            locale: currentLocale,
            onScheduleChanged: { await reminders.refresh() }
        )
    }
    func dailyBuilder(_ context: SmartEditorContext) -> SessionBuilderViewModel {
        SessionBuilderViewModel(workouts: workouts, exercises: exercises, smartContext: context,
                                locale: currentLocale, onScheduleChanged: { await reminders.refresh() })
    }
    func notifications() -> NotificationsViewModel {
        NotificationsViewModel(preferences: preferences, reminders: reminders, openSystemSettings: {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return false }
            return await UIApplication.shared.open(url)
        })
    }
    func smart(workoutID: UUID?, targets: [String] = [], opensPreview: Bool = false) -> SmartSelectionViewModel {
        SmartSelectionViewModel(workouts: workouts, exercises: exercises, variants: smartVariants,
            workoutID: workoutID, targets: targets, equipmentMode: configuration.smartEquipmentMode, opensPreview: opensPreview, locale: currentLocale)
    }
    func active(workoutID: UUID, reviewedWorkout: WorkoutSnapshot? = nil, recovery: ActiveWorkoutSnapshot? = nil) -> ActiveWorkoutViewModel {
        var initialElapsedSeconds = 0
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment["ONLYBODY_SCREENSHOT_FIXTURE"] == "populated",
           environment["ONLYBODY_UI_FIXTURE"] == "catalog",
           environment["ONLYBODY_UI_STORE"].flatMap(UUID.init(uuidString:)) != nil,
           let raw = environment["ONLYBODY_SCREENSHOT_ELAPSED_SECONDS"].flatMap(Int.init) {
            initialElapsedSeconds = max(0, raw)
        }
        #endif
        return ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workoutID,
            preferences: preferences,
            reviewedWorkout: reviewedWorkout,
            recovery: recovery,
            initialElapsedSeconds: initialElapsedSeconds,
            integrations: ActiveWorkoutIntegrations(
                exercises: exercises,
                restAlerts: restAlerts,
                liveActivity: liveActivity,
                watchSync: watchSync,
                activeWorkouts: activeWorkouts,
                healthWorkouts: healthWorkouts,
                healthActivityType: configuration.healthActivityType,
                smartVariants: smartVariants,
                smartEquipmentMode: configuration.smartEquipmentMode,
                productBrand: configuration.brand,
                productDisplayName: configuration.displayName,
                alwaysShowsWeight: configuration.alwaysShowsWeight
            )
        )
    }
    func exerciseHistory(exerciseName: String) -> ExerciseHistoryViewModel {
        ExerciseHistoryViewModel(exerciseName: exerciseName, sessions: sessions, preferences: preferences)
    }
    func movement(_ exercise: ExerciseSnapshot) -> MovementDetailViewModel {
        var allowsVideoLoading = true
        var localPlayerDocument: YouTubeEmbedDocument?
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        let isPreview = environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        let isOfflineUITest = ["ready", "web"].contains(environment["ONLYBODY_DEMONSTRATION_FIXTURE"] ?? "")
            && environment["ONLYBODY_UI_FIXTURE"] == "catalog"
            && environment["ONLYBODY_UI_STORE"].flatMap(UUID.init(uuidString:)) != nil
        allowsVideoLoading = !isPreview && !isOfflineUITest
        if isOfflineUITest && environment["ONLYBODY_DEMONSTRATION_FIXTURE"] == "web" {
            localPlayerDocument = .localFixture
        }
        #endif
        return MovementDetailViewModel(
            exercise: exercise,
            demonstration: ExerciseDemonstrationCatalog.demonstration(for: exercise.name),
            techniqueTips: ExerciseTechniqueCatalog.tips(for: exercise.name),
            shareURL: ExerciseShareLink.url(for: exercise.name, brand: configuration.brand),
            bundleIdentifier: Bundle.main.bundleIdentifier ?? "",
            allowsVideoLoading: allowsVideoLoading,
            localPlayerDocument: localPlayerDocument,
            network: SystemNetworkAvailabilitySource(), locale: currentLocale
        )
    }
}
