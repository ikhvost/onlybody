import Foundation

/// Distinguishes personal record types earned during a completed session.
nonisolated enum WorkoutCompletionRecordKind: String, Equatable, Sendable, CaseIterable {
    case maxWeight
    case maxSetReps
    case exerciseVolume
}
