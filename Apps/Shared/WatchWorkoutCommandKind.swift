import Foundation

/// Idempotent action commands sent from Apple Watch to the active workout on iPhone.
nonisolated enum WatchWorkoutCommandKind: Codable, Sendable, Equatable {
    case setCompletion(setID: WorkoutSetID, isDone: Bool)
    case updateReps(setID: WorkoutSetID, reps: Int)
    case updateWeightKg(setID: WorkoutSetID, weightKg: Double)
    case extendRest(seconds: Int)
    case skipRest
    case startHold(setID: WorkoutSetID)
    case stopHold(setID: WorkoutSetID, elapsedSeconds: Int)
    case healthSessionActive(sessionID: UUID)
    case endSession(recordedHealthWorkout: Bool)
}
