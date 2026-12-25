#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
final class MockActiveWorkoutRepository: ActiveWorkoutRepository {
    var snapshot: ActiveWorkoutSnapshot?
    var shouldThrow = false
    var writes: [ActiveWorkoutSnapshot] = []
    func load() async throws -> ActiveWorkoutSnapshot? {
        if shouldThrow { throw TestError.expectedFailure }
        return snapshot
    }
    func save(_ snapshot: ActiveWorkoutSnapshot) async throws {
        if shouldThrow { throw TestError.expectedFailure }
        writes.append(snapshot)
        self.snapshot = snapshot
    }
    func clear() async throws {
        if shouldThrow { throw TestError.expectedFailure }
        snapshot = nil
    }
}
