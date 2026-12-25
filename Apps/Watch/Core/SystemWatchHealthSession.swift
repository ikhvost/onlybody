import Foundation
import HealthKit
import OSLog

/// Manages HKWorkoutSession, HKLiveWorkoutBuilder, and companion mirroring on Apple Watch.
@MainActor
final class SystemWatchHealthSession: NSObject, WatchHealthSession {
    private let logger = Logger(subsystem: "WatchHealth", category: "WorkoutSession")
    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var activeActivityType: HealthWorkoutActivityType?
    private var isStarting = false

    private(set) var isRunning = false
    private(set) var heartRateBPM: Double?
    private(set) var activeEnergyKcal: Double?

    var onMetricsChanged: (@MainActor (Double?, Double?) -> Void)?
    var onDataReceived: (@MainActor (Data) -> Void)?
    var onSessionStateChanged: (@MainActor (Bool) -> Void)?

    func startIfAuthorized(activityType: HealthWorkoutActivityType) async -> Bool {
        if isRunning {
            return true
        }
        guard !isStarting else { return false }
        guard HKHealthStore.isHealthDataAvailable() else { return false }

        isStarting = true
        defer { isStarting = false }

        let shareTypes: Set<HKSampleType> = [
            HKObjectType.workoutType(),
            HKQuantityType(.activeEnergyBurned)
        ]
        let readTypes: Set<HKObjectType> = [
            HKQuantityType(.heartRate),
            HKQuantityType(.activeEnergyBurned)
        ]

        do {
            try await healthStore.requestAuthorization(toShare: shareTypes, read: readTypes)
        } catch {
            logger.notice("Watch HealthKit authorization failed: \(error.localizedDescription)")
            return false
        }

        let workoutAuth = healthStore.authorizationStatus(for: HKObjectType.workoutType())
        guard workoutAuth == .sharingAuthorized else {
            return false
        }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = Self.hkActivityType(for: activityType)
        configuration.locationType = .unknown

        do {
            let workoutSession = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            let workoutBuilder = workoutSession.associatedWorkoutBuilder()
            workoutBuilder.dataSource = HKLiveWorkoutDataSource(
                healthStore: healthStore,
                workoutConfiguration: configuration
            )
            workoutSession.delegate = self
            workoutBuilder.delegate = self

            session = workoutSession
            builder = workoutBuilder
            activeActivityType = activityType
            heartRateBPM = nil
            activeEnergyKcal = nil

            let startDate = Date.now
            workoutSession.startActivity(with: startDate)
            try await workoutBuilder.beginCollection(at: startDate)
            isRunning = true
            onSessionStateChanged?(true)

            do {
                try await workoutSession.startMirroringToCompanionDevice()
            } catch {
                logger.notice("Could not start mirroring to companion iPhone: \(error.localizedDescription)")
            }
            return true
        } catch {
            logger.error("Could not start HKWorkoutSession: \(error.localizedDescription)")
            cleanupReferences()
            return false
        }
    }

    func send(_ data: Data) async -> Bool {
        guard let session, isRunning else { return false }
        do {
            try await session.sendToRemoteWorkoutSession(data: data)
            return true
        } catch {
            logger.notice("Could not send mirrored workout data: \(error.localizedDescription)")
            return false
        }
    }

    func finish(sessionID: UUID, workoutName: String) async -> Bool {
        guard let session, let builder else {
            cleanupReferences()
            return false
        }

        let endDate = Date.now
        var metadata: [String: Any] = [
            HKMetadataKeyExternalUUID: sessionID.uuidString,
            HKMetadataKeySyncIdentifier: sessionID.uuidString,
            HKMetadataKeySyncVersion: 1
        ]
        let trimmedName = workoutName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            metadata[HKMetadataKeyWorkoutBrandName] = trimmedName
        }

        var didSave = false
        do {
            try await builder.addMetadata(metadata)
            session.end()
            try await builder.endCollection(at: endDate)
            didSave = (try await builder.finishWorkout()) != nil
        } catch {
            logger.error("Could not finish HKWorkoutSession: \(error.localizedDescription)")
            session.end()
            builder.discardWorkout()
        }

        cleanupReferences()
        return didSave
    }

    func discard() async {
        if let session, let builder {
            session.end()
            builder.discardWorkout()
        }
        cleanupReferences()
    }

    private func cleanupReferences() {
        session?.delegate = nil
        builder?.delegate = nil
        session = nil
        builder = nil
        activeActivityType = nil
        heartRateBPM = nil
        activeEnergyKcal = nil
        if isRunning {
            isRunning = false
            onSessionStateChanged?(false)
        }
        onMetricsChanged?(nil, nil)
    }

    private func updateStatistics(from builder: HKLiveWorkoutBuilder, types: Set<HKSampleType>) {
        let heartRateType = HKQuantityType(.heartRate)
        if types.contains(heartRateType),
           let statistics = builder.statistics(for: heartRateType) {
            let unit = HKUnit.count().unitDivided(by: .minute())
            if let value = statistics.mostRecentQuantity()?.doubleValue(for: unit) {
                heartRateBPM = value
            }
        }

        let energyType = HKQuantityType(.activeEnergyBurned)
        if types.contains(energyType),
           let statistics = builder.statistics(for: energyType) {
            if let value = statistics.sumQuantity()?.doubleValue(for: .kilocalorie()) {
                activeEnergyKcal = value
            }
        }

        onMetricsChanged?(heartRateBPM, activeEnergyKcal)
    }

    private static func hkActivityType(for activityType: HealthWorkoutActivityType) -> HKWorkoutActivityType {
        switch activityType {
        case .functionalStrengthTraining:
            return .functionalStrengthTraining
        case .traditionalStrengthTraining:
            return .traditionalStrengthTraining
        }
    }
}

extension SystemWatchHealthSession: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {
        Task { @MainActor [weak self] in
            guard let self, self.session === workoutSession else { return }
            let running = toState == .running || toState == .paused
            if toState == .ended || toState == .stopped {
                self.isRunning = false
                self.onSessionStateChanged?(false)
            } else if running && !self.isRunning {
                self.isRunning = true
                self.onSessionStateChanged?(true)
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: any Error) {
        let description = error.localizedDescription
        Task { @MainActor [weak self] in
            self?.logger.error("HKWorkoutSession failed: \(description)")
            self?.cleanupReferences()
        }
    }

    nonisolated func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didReceiveDataFromRemoteWorkoutSession data: [Data]
    ) {
        Task { @MainActor [weak self] in
            for chunk in data {
                self?.onDataReceived?(chunk)
            }
        }
    }
}

extension SystemWatchHealthSession: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilder(
        _ workoutBuilder: HKLiveWorkoutBuilder,
        didCollectDataOf collectedTypes: Set<HKSampleType>
    ) {
        Task { @MainActor [weak self] in
            guard let self, self.builder === workoutBuilder else { return }
            self.updateStatistics(from: workoutBuilder, types: collectedTypes)
        }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
}
