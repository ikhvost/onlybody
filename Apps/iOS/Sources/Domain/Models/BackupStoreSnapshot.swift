import Foundation

/// Detached snapshot of all user training entities owned by the persistent store.
nonisolated struct BackupStoreSnapshot: Equatable, Sendable {
    var workouts: [WorkoutSnapshot]
    var sessions: [SessionSnapshot]
    var smartDailyVariants: [SmartDailyVariant]
}
