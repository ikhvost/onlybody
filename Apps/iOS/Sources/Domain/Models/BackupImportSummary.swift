import Foundation

/// Counts of restored workouts and sessions shown after a backup import completes.
nonisolated struct BackupImportSummary: Equatable, Sendable {
    let workoutCount: Int
    let sessionCount: Int
}
