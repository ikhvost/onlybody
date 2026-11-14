/// Only edited or completed rows are materialized, even for very large plans.
nonisolated struct WorkoutSetDraft: Codable, Sendable {
    var reps: Int
    var weightKg: Double = 0
    var isDone = false
    var repsInput: String?
    var weightInput: String?
    var invalidReps = false
    var invalidWeight = false
}
