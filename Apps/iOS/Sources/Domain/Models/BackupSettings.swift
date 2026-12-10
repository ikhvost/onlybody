import Foundation

/// Persisted user preferences included in an on-device backup archive.
nonisolated struct BackupSettings: Codable, Equatable, Sendable {
    var isTimerSoundEnabled: Bool
    var keepsScreenAwake: Bool
    var areWorkoutRemindersEnabled: Bool
    var workoutReminderMinutes: Int
    var weightUnit: WeightUnit
    var appLanguage: AppLanguage

    private enum CodingKeys: String, CodingKey {
        case isTimerSoundEnabled
        case keepsScreenAwake
        case areWorkoutRemindersEnabled
        case workoutReminderMinutes
        case weightUnit
        case appLanguage
    }

    init(
        isTimerSoundEnabled: Bool,
        keepsScreenAwake: Bool = true,
        areWorkoutRemindersEnabled: Bool,
        workoutReminderMinutes: Int,
        weightUnit: WeightUnit,
        appLanguage: AppLanguage
    ) {
        self.isTimerSoundEnabled = isTimerSoundEnabled
        self.keepsScreenAwake = keepsScreenAwake
        self.areWorkoutRemindersEnabled = areWorkoutRemindersEnabled
        self.workoutReminderMinutes = workoutReminderMinutes
        self.weightUnit = weightUnit
        self.appLanguage = appLanguage
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isTimerSoundEnabled = try container.decode(Bool.self, forKey: .isTimerSoundEnabled)
        keepsScreenAwake = try container.decodeIfPresent(Bool.self, forKey: .keepsScreenAwake) ?? true
        areWorkoutRemindersEnabled = try container.decode(Bool.self, forKey: .areWorkoutRemindersEnabled)
        workoutReminderMinutes = try container.decode(Int.self, forKey: .workoutReminderMinutes)
        weightUnit = try container.decode(WeightUnit.self, forKey: .weightUnit)
        appLanguage = try container.decode(AppLanguage.self, forKey: .appLanguage)
    }
}
