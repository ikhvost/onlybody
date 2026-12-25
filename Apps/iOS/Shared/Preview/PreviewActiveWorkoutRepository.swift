#if DEBUG
/// Previews never open or write a recovery file.
struct PreviewActiveWorkoutRepository: ActiveWorkoutRepository {
    func load() async throws -> ActiveWorkoutSnapshot? { nil }
    func save(_ snapshot: ActiveWorkoutSnapshot) async throws {}
    func clear() async throws {}
}
#endif
