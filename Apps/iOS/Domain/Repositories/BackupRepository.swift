import Foundation

/// Atomically exports and replaces user training data while preserving catalog consistency.
@MainActor
protocol BackupRepository: Sendable {
    /// Returns detached snapshots of all saved workouts, sessions, and Smart daily variants.
    func exportStore() async throws -> BackupStoreSnapshot
    /// Atomically replaces workouts, sessions, and Smart daily variants; failure leaves stored data unchanged.
    func replaceStore(with snapshot: BackupStoreSnapshot) async throws
}
