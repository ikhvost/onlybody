import Foundation

/// Identifiable command envelope ensuring duplicate deliveries are processed at most once.
nonisolated struct WatchWorkoutCommand: Codable, Sendable, Equatable, Identifiable {
    var id: UUID = UUID()
    var sessionID: UUID
    var kind: WatchWorkoutCommandKind
    var sentAt: Date = Date.now
}
