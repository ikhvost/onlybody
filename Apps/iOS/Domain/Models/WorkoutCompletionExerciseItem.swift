import Foundation

/// Aggregated summary of one completed exercise in a finished workout session.
nonisolated struct WorkoutCompletionExerciseItem: Identifiable, Equatable, Sendable {
    let id: UUID
    let order: Int
    let exerciseName: String
    let primaryMuscles: [String]
    let supportingMuscles: [String]
    let plannedSets: Int
    let setReps: [Int]
    let setWeightsKg: [Double]
    let totalReps: Int
    let totalVolumeKg: Double
    let maxWeightKg: Double
    let delta: WorkoutCompletionExerciseDelta?
    let records: [WorkoutCompletionRecord]

    var hasWeightedSets: Bool {
        setWeightsKg.contains { $0 > 0 }
    }

    var isTimed: Bool { ExerciseMeasurement.isTimed(exerciseName) }
}
