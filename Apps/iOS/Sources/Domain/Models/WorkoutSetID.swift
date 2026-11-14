import Foundation

/// Stable within a session even when exercise occurrences are reordered.
nonisolated struct WorkoutSetID: Hashable, Sendable, Codable {
    let itemID: UUID
    let index: Int
}
