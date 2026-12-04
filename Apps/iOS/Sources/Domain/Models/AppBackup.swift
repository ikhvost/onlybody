import Foundation

/// Versioned portable backup containing workouts, history, Smart plans, and preferences.
nonisolated struct AppBackup: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var product: ProductBrand
    var appVersion: String
    var exportedAt: Date
    var workouts: [WorkoutSnapshot]
    var sessions: [SessionSnapshot]
    var smartDailyVariants: [SmartDailyVariant]
    var settings: BackupSettings

    var storeSnapshot: BackupStoreSnapshot {
        BackupStoreSnapshot(
            workouts: workouts,
            sessions: sessions,
            smartDailyVariants: smartDailyVariants
        )
    }
}
