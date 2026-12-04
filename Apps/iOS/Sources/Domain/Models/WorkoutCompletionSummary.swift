import Foundation

/// Full derived summary displayed on the post-workout completion screen and share card.
nonisolated struct WorkoutCompletionSummary: Equatable, Sendable {
    let workoutName: String
    let finishedAt: Date
    let durationSeconds: Int
    let completedSets: Int
    let plannedSets: Int
    let totalReps: Int
    let totalVolumeKg: Double
    let hasWeightedSets: Bool
    let durationDeltaSeconds: Int?
    let muscleSummary: WorkoutMuscleSummary
    let exercises: [WorkoutCompletionExerciseItem]
    let records: [WorkoutCompletionRecord]
    let streakStats: StreakStats
    let isNewLongestStreak: Bool
    let streakIncreased: Bool
    let activityHeatmap: ActivityHeatmap

    /// Exercises targeting `muscle`, ordered primary-first and then by workout order.
    func exercises(targeting muscle: String) -> [(item: WorkoutCompletionExerciseItem, isPrimary: Bool)] {
        let primary = exercises.compactMap { item -> (WorkoutCompletionExerciseItem, Bool)? in
            item.primaryMuscles.contains(muscle) ? (item, true) : nil
        }
        let supporting = exercises.compactMap { item -> (WorkoutCompletionExerciseItem, Bool)? in
            !item.primaryMuscles.contains(muscle) && item.supportingMuscles.contains(muscle) ? (item, false) : nil
        }
        return primary + supporting
    }
}
