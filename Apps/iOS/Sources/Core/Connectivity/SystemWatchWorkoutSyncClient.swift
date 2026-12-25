import Foundation
import HealthKit
import OSLog
import WatchConnectivity

/// Bridges active workout state and wrist commands via HKWorkoutSession mirroring and WatchConnectivity.
@MainActor
final class SystemWatchWorkoutSyncClient: NSObject, WatchWorkoutSyncClient {
    private let logger = Logger(subsystem: "WatchSync", category: "Connectivity")
    private let codec = WatchWireCodec()
    private let healthStore = HKHealthStore()
    private var commandHandler: (@MainActor (WatchWorkoutCommand) -> Void)?
    private var deduplicator = WatchCommandDeduplicator()
    private var mirroredSession: HKWorkoutSession?
    private var isMirroredSessionActive = false
    private var hasReceivedActiveWatchSignal = false
    private var sendTask: Task<Void, Never>?

    var isWatchSessionActive: Bool {
        if isMirroredSessionActive {
            return true
        }
        guard WCSession.isSupported() else { return false }
        let session = WCSession.default
        return session.activationState == .activated && session.isReachable && hasReceivedActiveWatchSignal
    }

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
        if HKHealthStore.isHealthDataAvailable() {
            healthStore.workoutSessionMirroringStartHandler = { [weak self] mirrored in
                Task { @MainActor [weak self] in
                    self?.attachMirroredSession(mirrored)
                }
            }
        }
    }

    func setCommandHandler(_ handler: (@MainActor (WatchWorkoutCommand) -> Void)?) {
        commandHandler = handler
        if handler == nil {
            hasReceivedActiveWatchSignal = false
        }
    }

    func requestWatchWorkoutLaunch(activityType: HealthWorkoutActivityType) {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        guard WCSession.isSupported(),
              WCSession.default.isPaired,
              WCSession.default.isWatchAppInstalled else { return }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = Self.hkActivityType(for: activityType)
        configuration.locationType = .unknown

        Task { [healthStore, logger] in
            do {
                try await healthStore.startWatchApp(toHandle: configuration)
            } catch {
                logger.notice("Could not launch Watch app: \(error.localizedDescription)")
            }
        }
    }

    func publish(_ envelope: WatchWorkoutEnvelope) {
        let data: Data
        do {
            data = try codec.encode(.envelope(envelope))
        } catch {
            logger.error("Could not encode watch workout envelope: \(error.localizedDescription)")
            return
        }

        if let mirroredSession, isMirroredSessionActive {
            let previous = sendTask
            sendTask = Task { [logger] in
                await previous?.value
                do {
                    try await mirroredSession.sendToRemoteWorkoutSession(data: data)
                } catch {
                    logger.notice("Could not mirror workout state to Watch: \(error.localizedDescription)")
                }
            }
        }

        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        let dictionary: [String: Any] = [WatchWireCodec.payloadKey: data]
        do {
            try session.updateApplicationContext(dictionary)
        } catch {
            logger.notice("Could not update watch application context: \(error.localizedDescription)")
        }

        if !isMirroredSessionActive, session.isReachable {
            session.sendMessage(dictionary, replyHandler: nil) { [logger] error in
                logger.notice("Could not send watch workout message: \(error.localizedDescription)")
            }
        }
    }

    private func attachMirroredSession(_ session: HKWorkoutSession) {
        mirroredSession?.delegate = nil
        mirroredSession = session
        session.delegate = self
        isMirroredSessionActive = session.state != .ended && session.state != .stopped
        hasReceivedActiveWatchSignal = isMirroredSessionActive
    }

    private func handleIncomingData(_ data: Data) {
        do {
            let message = try codec.decode(data)
            guard case .command(let command) = message else { return }
            guard deduplicator.markIfNew(command.id) else { return }
            hasReceivedActiveWatchSignal = true
            commandHandler?(command)
        } catch {
            logger.error("Could not decode incoming watch command: \(error.localizedDescription)")
        }
    }

    private func handleIncomingDictionary(_ dictionary: [String: Any]) {
        guard let data = dictionary[WatchWireCodec.payloadKey] as? Data else { return }
        handleIncomingData(data)
    }

    private func handleSessionStateChange(_ state: HKWorkoutSessionState, session: HKWorkoutSession) {
        guard mirroredSession === session else { return }
        switch state {
        case .ended, .stopped:
            isMirroredSessionActive = false
            hasReceivedActiveWatchSignal = false
            mirroredSession = nil
        case .running, .paused, .prepared, .notStarted:
            isMirroredSessionActive = true
        @unknown default:
            break
        }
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

extension SystemWatchWorkoutSyncClient: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        if let error {
            let description = error.localizedDescription
            Task { @MainActor [weak self] in
                self?.logger.notice("WCSession activation failed: \(description)")
            }
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let data = message[WatchWireCodec.payloadKey] as? Data else { return }
        Task { @MainActor [weak self] in
            self?.handleIncomingData(data)
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo[WatchWireCodec.payloadKey] as? Data else { return }
        Task { @MainActor [weak self] in
            self?.handleIncomingData(data)
        }
    }
}

extension SystemWatchWorkoutSyncClient: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {
        Task { @MainActor [weak self] in
            self?.handleSessionStateChange(toState, session: workoutSession)
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: any Error) {
        let description = error.localizedDescription
        Task { @MainActor [weak self] in
            self?.logger.notice("Mirrored workout session failed: \(description)")
            self?.isMirroredSessionActive = false
            self?.mirroredSession = nil
        }
    }

    nonisolated func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didReceiveDataFromRemoteWorkoutSession data: [Data]
    ) {
        Task { @MainActor [weak self] in
            for chunk in data {
                self?.handleIncomingData(chunk)
            }
        }
    }
}
