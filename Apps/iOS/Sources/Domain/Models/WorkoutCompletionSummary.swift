import Foundation

/// Full derived summary displayed on the post-workout completion screen and share card.
nonisolated struct WorkoutCompletionSummary: Equatable, Sendable {
    let workoutName: String
    let finishedAt: Date
    let durationSeconds: Int
    let completedSets: Int
    let plannedSets: Int
    let totalReps: Int
    let totalHoldSeconds: Int
    let totalVolumeKg: Double
    let hasWeightedSets: Bool
    let durationDeltaSeconds: Int?
    let muscleSummary: WorkoutMuscleSummary
    let exercises: [WorkoutCompletionExerciseItem]
    let records: [WorkoutCompletionRecord]
    let streakStats: StreakStats
}
