#if DEBUG
import Foundation

/// Preview and isolated UI test stand-in that avoids system HealthKit prompts.
@MainActor
final class PreviewHealthWorkoutClient: HealthWorkoutClient {
    var status: HealthWorkoutAuthorization

    init(status: HealthWorkoutAuthorization = .notDetermined) {
        self.status = status
    }

    func authorizationStatus() -> HealthWorkoutAuthorization {
        status
    }

    func requestWriteAuthorization() async throws {
        if status == .notDetermined {
            status = .authorized
        }
    }

    func saveWorkout(_ record: HealthWorkoutRecord) async throws {}

    func deleteWorkout(sessionID: UUID) async throws {}
}
#endif
