import Foundation

/// Top-level workout lifecycle payload pushed from iPhone to Apple Watch.
nonisolated enum WatchWorkoutEnvelope: Codable, Sendable, Equatable {
    case active(WatchWorkoutState)
    case ended(sessionID: UUID, discarded: Bool)
}
