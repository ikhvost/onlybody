import Foundation

/// Persisted user preferences included in an on-device backup archive.
nonisolated struct BackupSettings: Codable, Equatable, Sendable {
    var isTimerSoundEnabled: Bool
    var keepsScreenAwake: Bool
    var isAppleHealthEnabled: Bool
    var areWorkoutRemindersEnabled: Bool
    var workoutReminderMinutes: Int
    var weightUnit: WeightUnit
    var appLanguage: AppLanguage
    var weeklyStreakGoal: Int

    private enum CodingKeys: String, CodingKey {
        case isTimerSoundEnabled
        case keepsScreenAwake
        case isAppleHealthEnabled
        case areWorkoutRemindersEnabled
        case workoutReminderMinutes
        case weightUnit
        case appLanguage
        case weeklyStreakGoal
    }

    init(
        isTimerSoundEnabled: Bool,
        keepsScreenAwake: Bool = true,
        isAppleHealthEnabled: Bool = false,
        areWorkoutRemindersEnabled: Bool,
        workoutReminderMinutes: Int,
        weightUnit: WeightUnit,
        appLanguage: AppLanguage,
        weeklyStreakGoal: Int = StreakCalculator.defaultWeeklyGoal
    ) {
        self.isTimerSoundEnabled = isTimerSoundEnabled
        self.keepsScreenAwake = keepsScreenAwake
        self.isAppleHealthEnabled = isAppleHealthEnabled
        self.areWorkoutRemindersEnabled = areWorkoutRemindersEnabled
        self.workoutReminderMinutes = workoutReminderMinutes
        self.weightUnit = weightUnit
        self.appLanguage = appLanguage
        self.weeklyStreakGoal = weeklyStreakGoal
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isTimerSoundEnabled = try container.decode(Bool.self, forKey: .isTimerSoundEnabled)
        keepsScreenAwake = try container.decodeIfPresent(Bool.self, forKey: .keepsScreenAwake) ?? true
        isAppleHealthEnabled = try container.decodeIfPresent(Bool.self, forKey: .isAppleHealthEnabled) ?? false
        areWorkoutRemindersEnabled = try container.decode(Bool.self, forKey: .areWorkoutRemindersEnabled)
        workoutReminderMinutes = try container.decode(Int.self, forKey: .workoutReminderMinutes)
        weightUnit = try container.decode(WeightUnit.self, forKey: .weightUnit)
        appLanguage = try container.decode(AppLanguage.self, forKey: .appLanguage)
        weeklyStreakGoal = try container.decodeIfPresent(Int.self, forKey: .weeklyStreakGoal) ?? StreakCalculator.defaultWeeklyGoal
    }
}
