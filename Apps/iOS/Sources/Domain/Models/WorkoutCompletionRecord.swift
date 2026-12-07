import Foundation

/// A single personal record achieved in a completed workout session.
nonisolated struct WorkoutCompletionRecord: Identifiable, Equatable, Sendable {
    let id: String
    let exerciseName: String
    let kind: WorkoutCompletionRecordKind
    let value: Double
    let previousValue: Double?
    let isWeighted: Bool

    var isTimed: Bool { ExerciseMeasurement.isTimed(exerciseName) }
}
