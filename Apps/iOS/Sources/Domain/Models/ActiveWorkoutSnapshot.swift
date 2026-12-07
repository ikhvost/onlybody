import Foundation

/// A versioned recovery checkpoint independent of the workout template and history store.
nonisolated struct ActiveWorkoutSnapshot: Codable, Sendable {
    var version = 1
    var sessionID: UUID
    var workout: WorkoutSnapshot
    var startedAt: Date
    var finishedAt: Date?
    var currentItemID: UUID?
    var viewedItemID: UUID?
    var showsExerciseList: Bool
    var rows: [WorkoutSetID: WorkoutSetDraft]
    var previousPerformances: [String: [SessionItemSnapshot]]
    var previousOccurrence: [UUID: Int]
    var revealedWeightExercises: Set<UUID>
    var restOrigin: WorkoutSetID?
    var restStartedAt: Date?
    var restDeadline: Date?
    var holdTargetOverrides: [UUID: Int]?
}
