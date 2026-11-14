/// Stores one unfinished session; writes replace the complete checkpoint atomically.
@MainActor
protocol ActiveWorkoutRepository {
    func load() async throws -> ActiveWorkoutSnapshot?
    func save(_ snapshot: ActiveWorkoutSnapshot) async throws
    func clear() async throws
}
