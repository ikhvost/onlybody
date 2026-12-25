import Foundation

/// Inputs required to derive a post-workout completion summary.
nonisolated struct WorkoutCompletionSummaryInput: Sendable {
    let sessionID: UUID
    let workoutName: String
    let finishedAt: Date
    let durationSeconds: Int
    let items: [WorkoutItemSnapshot]
    let completedRows: [WorkoutSetID: WorkoutSetDraft]
    let priorSessions: [SessionSnapshot]
    var weeklyStreakGoal: Int = StreakCalculator.defaultWeeklyGoal
    var calendar: Calendar = .current
}
