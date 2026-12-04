import Foundation

/// Comparison between the completed exercise performance and the user's prior performance.
nonisolated struct WorkoutCompletionExerciseDelta: Equatable, Sendable {
    let repsDelta: Int
    let volumeKgDelta: Double?
    let maxWeightKgDelta: Double?
}
