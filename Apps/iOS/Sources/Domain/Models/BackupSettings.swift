import Foundation

/// Persisted user preferences included in an on-device backup archive.
nonisolated struct BackupSettings: Codable, Equatable, Sendable {
    var isTimerSoundEnabled: Bool
    var areWorkoutRemindersEnabled: Bool
    var workoutReminderMinutes: Int
    var weightUnit: WeightUnit
    var appLanguage: AppLanguage
}
