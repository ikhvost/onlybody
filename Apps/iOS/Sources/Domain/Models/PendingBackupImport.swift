import Foundation

/// Decoded backup awaiting destructive user confirmation before replacing local data.
nonisolated struct PendingBackupImport: Equatable, Sendable {
    let backup: AppBackup

    var workoutCount: Int { backup.workouts.count }
    var sessionCount: Int { backup.sessions.count }
    var exportedAt: Date { backup.exportedAt }
}
