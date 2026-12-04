import Foundation

/// Persisted throttling history for native App Store review prompts.
nonisolated struct AppReviewHistory: Equatable, Sendable {
    var lastRequestedAt: Date?
    var lastRequestedVersion: String?
    var completedSessionsSinceLastRequest: Int = 0
}
