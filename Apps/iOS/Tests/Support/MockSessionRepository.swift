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
    var suspendSaves = false
    private var saveContinuation: CheckedContinuation<Void, Never>?
    var isWaitingToSave: Bool { saveContinuation != nil }

    func resumeSave() {
        saveContinuation?.resume()
        saveContinuation = nil
    }
    var savedSessions: [SessionSnapshot] = []
    var deletedIDs: [UUID] = []

    func allSessions() async throws -> [SessionSnapshot] {
        if shouldThrow {
            throw TestError.expectedFailure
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
    }

    func delete(by id: UUID) async throws {
        if shouldThrow {
            throw TestError.expectedFailure
        }
        deletedIDs.append(id)
        stubbedSessions.removeAll { $0.id == id }
    }
}
