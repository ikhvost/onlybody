import Foundation
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
final class MockHealthWorkoutClient: HealthWorkoutClient {
    var status: HealthWorkoutAuthorization = .notDetermined
    var statusAfterRequest: HealthWorkoutAuthorization = .authorized
    var requestShouldThrow = false
    var saveShouldThrow = false
    var deleteShouldThrow = false
    private(set) var requestCount = 0
    private(set) var savedWorkouts: [HealthWorkoutRecord] = []
    private(set) var deletedSessionIDs: [UUID] = []

    func authorizationStatus() -> HealthWorkoutAuthorization {
        status
    }

    func requestWriteAuthorization() async throws {
        requestCount += 1
        if requestShouldThrow {
            throw TestError.expectedFailure
        }
        status = statusAfterRequest
    }

    func saveWorkout(_ record: HealthWorkoutRecord) async throws {
        if saveShouldThrow {
            throw TestError.expectedFailure
        }
        savedWorkouts.append(record)
    }

    func deleteWorkout(sessionID: UUID) async throws {
        if deleteShouldThrow {
            throw TestError.expectedFailure
        }
        deletedSessionIDs.append(sessionID)
    }
}
