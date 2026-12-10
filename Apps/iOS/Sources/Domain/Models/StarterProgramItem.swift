/// One prescribed exercise in a starter program workout template.
nonisolated struct StarterProgramItem: Sendable, Equatable {
    let exerciseName: String
    let sets: Int
    let targetReps: Int
    let restSeconds: Int
}
