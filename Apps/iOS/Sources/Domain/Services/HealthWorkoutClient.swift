import Foundation

/// System boundary for writing and deleting this app's workouts in Apple Health.
@MainActor
protocol HealthWorkoutClient {
    func authorizationStatus() -> HealthWorkoutAuthorization
    func requestWriteAuthorization() async throws
    func saveWorkout(_ record: HealthWorkoutRecord) async throws
    func deleteWorkout(sessionID: UUID) async throws
}
