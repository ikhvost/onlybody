import Foundation
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
final class MockSessionRepository: SessionRepository {
    var stubbedSessions: [SessionSnapshot] = []
    var shouldThrow = false
    var suspendLoads = false
    var suspendSaves = false
    private var loadContinuation: CheckedContinuation<Void, Never>?
    private var saveContinuation: CheckedContinuation<Void, Never>?
    var isWaitingToLoad: Bool { loadContinuation != nil }
    var isWaitingToSave: Bool { saveContinuation != nil }
    private(set) var loadCallCount = 0

    func resumeLoad() {
        loadContinuation?.resume()
        loadContinuation = nil
    }

    func resumeSave() {
        saveContinuation?.resume()
        saveContinuation = nil
    }
    var savedSessions: [SessionSnapshot] = []
    var deletedIDs: [UUID] = []

    func allSessions() async throws -> [SessionSnapshot] {
        loadCallCount += 1
        if shouldThrow {
            throw TestError.expectedFailure
        }
        if suspendLoads {
            await withCheckedContinuation { loadContinuation = $0 }
        }
        return stubbedSessions
    }

    func save(_ session: SessionSnapshot) async throws {
        if shouldThrow {
            throw TestError.expectedFailure
        }
        if suspendSaves {
            await withCheckedContinuation { saveContinuation = $0 }
        }
        savedSessions.append(session)
        stubbedSessions.removeAll { $0.id == session.id }
        stubbedSessions.append(session)
    }

    func delete(by id: UUID) async throws {
        if shouldThrow {
            throw TestError.expectedFailure
        }
        deletedIDs.append(id)
        stubbedSessions.removeAll { $0.id == id }
    }
}
