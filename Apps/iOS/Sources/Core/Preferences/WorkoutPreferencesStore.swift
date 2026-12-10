import Foundation

/// Stores preferences in the product's local defaults, isolated by namespace during UI tests.
@MainActor
struct WorkoutPreferencesStore {
    private let defaults: UserDefaults
    private let timerSoundKey: String
    private let keepScreenAwakeKey: String
    private let appleHealthEnabledKey: String
    private let remindersEnabledKey: String
    private let reminderTimeKey: String
    private let weightUnitKey: String
    private let appLanguageKey: String
    private let weeklyStreakGoalKey: String

    init(defaults: UserDefaults = .standard, namespace: String? = nil) {
        self.defaults = defaults
        timerSoundKey = namespace.map { "\($0).timerSoundEnabled" } ?? "timerSoundEnabled"
        keepScreenAwakeKey = namespace.map { "\($0).keepScreenAwake" } ?? "keepScreenAwake"
        appleHealthEnabledKey = namespace.map { "\($0).appleHealthEnabled" } ?? "appleHealthEnabled"
        remindersEnabledKey = namespace.map { "\($0).workoutRemindersEnabled" } ?? "workoutRemindersEnabled"
        reminderTimeKey = namespace.map { "\($0).workoutReminderMinutes" } ?? "workoutReminderMinutes"
        weightUnitKey = namespace.map { "\($0).weightUnit" } ?? "weightUnit"
        appLanguageKey = namespace.map { "\($0).appLanguage" } ?? "appLanguage"
        weeklyStreakGoalKey = namespace.map { "\($0).weeklyStreakGoal" } ?? "weeklyStreakGoal"
    }

    func makePreferences() -> WorkoutPreferences {
        WorkoutPreferences(
            isTimerSoundEnabled: defaults.object(forKey: timerSoundKey) as? Bool ?? true,
            saveTimerSound: { defaults.set($0, forKey: timerSoundKey) },
            keepsScreenAwake: defaults.object(forKey: keepScreenAwakeKey) as? Bool ?? true,
            saveKeepScreenAwake: { defaults.set($0, forKey: keepScreenAwakeKey) },
            isAppleHealthEnabled: defaults.bool(forKey: appleHealthEnabledKey),
            saveAppleHealthEnabled: { defaults.set($0, forKey: appleHealthEnabledKey) },
            areWorkoutRemindersEnabled: defaults.bool(forKey: remindersEnabledKey),
            workoutReminderTime: WorkoutReminderTime(
                minutes: defaults.object(forKey: reminderTimeKey) as? Int ?? WorkoutReminderTime.defaultMinutes
            ),
            saveRemindersEnabled: { defaults.set($0, forKey: remindersEnabledKey) },
            saveReminderTime: { defaults.set($0.minutes, forKey: reminderTimeKey) },
            weightUnit: defaults.string(forKey: weightUnitKey).flatMap(WeightUnit.init(rawValue:)) ?? .kilograms,
            saveWeightUnit: { defaults.set($0.rawValue, forKey: weightUnitKey) },
            appLanguage: defaults.string(forKey: appLanguageKey).flatMap(AppLanguage.init(rawValue:)) ?? .system,
            saveAppLanguage: { defaults.set($0.rawValue, forKey: appLanguageKey) },
            weeklyStreakGoal: StreakCalculator.clampedWeeklyGoal(
                defaults.object(forKey: weeklyStreakGoalKey) as? Int ?? StreakCalculator.defaultWeeklyGoal
            ),
            saveWeeklyStreakGoal: {
                defaults.set(StreakCalculator.clampedWeeklyGoal($0), forKey: weeklyStreakGoalKey)
            }
        )
    }
}
