import Foundation
import HealthKit

/// Writes and removes this app's strength workouts in Apple Health without requesting read access.
@MainActor
final class SystemHealthWorkoutClient: HealthWorkoutClient {
    private lazy var store = HKHealthStore()

    func authorizationStatus() -> HealthWorkoutAuthorization {
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        switch store.authorizationStatus(for: HKObjectType.workoutType()) {
        case .notDetermined:
            return .notDetermined
        case .sharingDenied:
            return .denied
        case .sharingAuthorized:
            return .authorized
        @unknown default:
            return .denied
        }
    }

    func requestWriteAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        try await store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: [])
    }

    func saveWorkout(_ record: HealthWorkoutRecord) async throws {
        guard authorizationStatus() == .authorized else { return }
        try await Self.writeWorkout(record, using: store)
    }

    func deleteWorkout(sessionID: UUID) async throws {
        guard authorizationStatus() == .authorized else { return }
        try await Self.removeWorkout(sessionID: sessionID, using: store)
    }

    private nonisolated static func writeWorkout(
        _ record: HealthWorkoutRecord,
        using store: HKHealthStore
    ) async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = hkActivityType(for: record.activityType)
        configuration.locationType = .unknown

        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        let endDate = record.endDate > record.startDate
            ? record.endDate
            : record.startDate.addingTimeInterval(1)

        try await builder.beginCollection(at: record.startDate)
        try await builder.addMetadata(metadata(for: record))
        try await builder.endCollection(at: endDate)
        _ = try await builder.finishWorkout()
    }

    private nonisolated static func removeWorkout(
        sessionID: UUID,
        using store: HKHealthStore
    ) async throws {
        let predicate = HKQuery.predicateForObjects(
            withMetadataKey: HKMetadataKeyExternalUUID,
            allowedValues: [sessionID.uuidString]
        )
        _ = try await store.deleteObjects(of: HKObjectType.workoutType(), predicate: predicate)
    }

    private nonisolated static func hkActivityType(
        for activityType: HealthWorkoutActivityType
    ) -> HKWorkoutActivityType {
        switch activityType {
        case .functionalStrengthTraining:
            return .functionalStrengthTraining
        case .traditionalStrengthTraining:
            return .traditionalStrengthTraining
        }
    }

    private nonisolated static func metadata(for record: HealthWorkoutRecord) -> [String: Any] {
        var values: [String: Any] = [
            HKMetadataKeyExternalUUID: record.sessionID.uuidString,
            HKMetadataKeySyncIdentifier: record.sessionID.uuidString,
            HKMetadataKeySyncVersion: 1
        ]
        let trimmedName = record.workoutName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            values[HKMetadataKeyWorkoutBrandName] = trimmedName
        }
        return values
    }
}
