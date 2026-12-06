import Foundation

/// Persistence boundary exposing detached domain values.
@MainActor
protocol SessionRepository: Sendable {
    /// Returns detached history snapshots, newest first.
    func allSessions() async throws -> [SessionSnapshot]
    /// Upserts an entire session by UUID, making retries idempotent.
    func save(_ session: SessionSnapshot) async throws
    /// Deletes a saved session and its items atomically; missing IDs are a no-op.
    func delete(by id: UUID) async throws
}
