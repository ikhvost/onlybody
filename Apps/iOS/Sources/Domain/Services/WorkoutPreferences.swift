import Observation

/// Shared workout preferences, with persistence supplied by the composition root.
@MainActor
@Observable
final class WorkoutPreferences {
    var isTimerSoundEnabled: Bool {
        didSet {
            guard isTimerSoundEnabled != oldValue else { return }
            saveTimerSound(isTimerSoundEnabled)
        }
    }

    var keepsScreenAwake: Bool {
        didSet {
            guard keepsScreenAwake != oldValue else { return }
            saveKeepScreenAwake(keepsScreenAwake)
        }
    }

    var isAppleHealthEnabled: Bool {
        didSet {
            guard isAppleHealthEnabled != oldValue else { return }
            saveAppleHealthEnabled(isAppleHealthEnabled)
        }
    }

    private let saveTimerSound: @MainActor (Bool) -> Void
    private let saveKeepScreenAwake: @MainActor (Bool) -> Void
    private let saveAppleHealthEnabled: @MainActor (Bool) -> Void
    private let saveRemindersEnabled: @MainActor (Bool) -> Void
    private let saveReminderTime: @MainActor (WorkoutReminderTime) -> Void
    private let saveWeightUnit: @MainActor (WeightUnit) -> Void
    private let saveAppLanguage: @MainActor (AppLanguage) -> Void
    private let saveWeeklyStreakGoal: @MainActor (Int) -> Void

    var weeklyStreakGoal: Int {
        didSet {
            let clamped = StreakCalculator.clampedWeeklyGoal(weeklyStreakGoal)
            if weeklyStreakGoal != clamped {
                weeklyStreakGoal = clamped
                return
            }
            guard weeklyStreakGoal != oldValue else { return }
            saveWeeklyStreakGoal(weeklyStreakGoal)
        }
    }

    var appLanguage: AppLanguage {
        didSet {
            guard appLanguage != oldValue else { return }
            saveAppLanguage(appLanguage)
        }
    }

    var weightUnit: WeightUnit {
        didSet {
            guard weightUnit != oldValue else { return }
            saveWeightUnit(weightUnit)
        }
    }

    var areWorkoutRemindersEnabled: Bool {
        didSet {
            guard areWorkoutRemindersEnabled != oldValue else { return }
            saveRemindersEnabled(areWorkoutRemindersEnabled)
        }
    }

    var workoutReminderTime: WorkoutReminderTime {
        didSet {
            guard workoutReminderTime != oldValue else { return }
            saveReminderTime(workoutReminderTime)
        }
    }

    init(
        isTimerSoundEnabled: Bool = true,
        saveTimerSound: @escaping @MainActor (Bool) -> Void = { _ in },
        keepsScreenAwake: Bool = true,
        saveKeepScreenAwake: @escaping @MainActor (Bool) -> Void = { _ in },
        isAppleHealthEnabled: Bool = false,
        saveAppleHealthEnabled: @escaping @MainActor (Bool) -> Void = { _ in },
        areWorkoutRemindersEnabled: Bool = false,
        workoutReminderTime: WorkoutReminderTime = WorkoutReminderTime(),
        saveRemindersEnabled: @escaping @MainActor (Bool) -> Void = { _ in },
        saveReminderTime: @escaping @MainActor (WorkoutReminderTime) -> Void = { _ in },
        weightUnit: WeightUnit = .kilograms,
        saveWeightUnit: @escaping @MainActor (WeightUnit) -> Void = { _ in },
        appLanguage: AppLanguage = .system,
        saveAppLanguage: @escaping @MainActor (AppLanguage) -> Void = { _ in },
        weeklyStreakGoal: Int = StreakCalculator.defaultWeeklyGoal,
        saveWeeklyStreakGoal: @escaping @MainActor (Int) -> Void = { _ in }
    ) {
        self.isTimerSoundEnabled = isTimerSoundEnabled
        self.saveTimerSound = saveTimerSound
        self.keepsScreenAwake = keepsScreenAwake
        self.saveKeepScreenAwake = saveKeepScreenAwake
        self.isAppleHealthEnabled = isAppleHealthEnabled
        self.saveAppleHealthEnabled = saveAppleHealthEnabled
        self.areWorkoutRemindersEnabled = areWorkoutRemindersEnabled
        self.workoutReminderTime = workoutReminderTime
        self.saveRemindersEnabled = saveRemindersEnabled
        self.saveReminderTime = saveReminderTime
        self.weightUnit = weightUnit
        self.saveWeightUnit = saveWeightUnit
        self.appLanguage = appLanguage
        self.saveAppLanguage = saveAppLanguage
        self.weeklyStreakGoal = StreakCalculator.clampedWeeklyGoal(weeklyStreakGoal)
        self.saveWeeklyStreakGoal = saveWeeklyStreakGoal
    }
}
