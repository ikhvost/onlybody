import Foundation
import HealthKit
import Observation
import OSLog

/// Coordinates active workout state, wrist inputs, haptics, and HealthKit session lifecycle.
@MainActor
@Observable
final class WatchWorkoutViewModel {
    private let logger = Logger(subsystem: "WatchApp", category: "ViewModel")
    private let codec = WatchWireCodec()
    private let healthSession: any WatchHealthSession
    private let connectivity: any WatchConnectivityBridge
    private let haptics: any WatchHaptics
    private let defaultActivityType: HealthWorkoutActivityType
    private let now: () -> Date

    private var reconciler = WatchStateReconciler()
    private var restHapticTask: Task<Void, Never>?
    private var holdHapticTask: Task<Void, Never>?
    private var scheduledRestDeadline: Date?
    private var scheduledHoldStart: Date?
    private var startedHealthSessionID: UUID?
    private var isFinishingSession = false

    let appName: String
    private(set) var state: WatchWorkoutState?
    private(set) var heartRateBPM: Double?
    private(set) var activeEnergyKcal: Double?
    private(set) var isHealthSessionRunning = false
    var crownField: WatchCrownField = .reps
    var selectedPage = 1
    var showEndConfirmation = false

    var displayLocale: Locale {
        state?.displayLocale ?? .autoupdatingCurrent
    }

    init(
        configuration: WatchAppConfiguration = .current,
        healthSession: any WatchHealthSession,
        connectivity: any WatchConnectivityBridge,
        haptics: any WatchHaptics,
        now: @escaping () -> Date = { Date.now }
    ) {
        self.appName = configuration.displayName
        self.defaultActivityType = configuration.healthActivityType
        self.healthSession = healthSession
        self.connectivity = connectivity
        self.haptics = haptics
        self.now = now

        healthSession.onMetricsChanged = { [weak self] bpm, kcal in
            self?.heartRateBPM = bpm
            self?.activeEnergyKcal = kcal
        }
        healthSession.onSessionStateChanged = { [weak self] running in
            self?.isHealthSessionRunning = running
        }
        healthSession.onDataReceived = { [weak self] data in
            self?.handleIncomingData(data)
        }
        connectivity.onDataReceived = { [weak self] data in
            self?.handleIncomingData(data)
        }
        connectivity.activate()
    }

    func handleWorkoutConfiguration(_ configuration: HKWorkoutConfiguration) {
        let activityType: HealthWorkoutActivityType =
            configuration.activityType == .traditionalStrengthTraining
            ? .traditionalStrengthTraining
            : .functionalStrengthTraining
        Task { [weak self] in
            guard let self else { return }
            let started = await self.healthSession.startIfAuthorized(activityType: activityType)
            if started, let sessionID = self.state?.sessionID {
                self.startedHealthSessionID = sessionID
                self.sendCommand(
                    WatchWorkoutCommand(sessionID: sessionID, kind: .healthSessionActive(sessionID: sessionID)),
                    guaranteed: true
                )
            }
        }
    }

    func stepReps(increasing: Bool) {
        guard let sessionID = state?.sessionID,
              let result = reconciler.stepReps(increasing: increasing) else { return }
        state = reconciler.state
        crownField = .reps
        haptics.playClick()
        sendCommand(
            WatchWorkoutCommand(sessionID: sessionID, kind: .updateReps(setID: result.setID, reps: result.reps)),
            guaranteed: false
        )
    }

    func stepWeight(increasing: Bool) {
        guard let sessionID = state?.sessionID,
              let result = reconciler.stepWeight(increasing: increasing) else { return }
        state = reconciler.state
        crownField = .weight
        haptics.playClick()
        sendCommand(
            WatchWorkoutCommand(sessionID: sessionID, kind: .updateWeightKg(setID: result.setID, weightKg: result.weightKg)),
            guaranteed: false
        )
    }

    func completeCurrentSet() {
        guard let sessionID = state?.sessionID,
              let setID = reconciler.completeCurrentSet() else { return }
        state = reconciler.state
        haptics.playSuccess()
        sendCommand(
            WatchWorkoutCommand(sessionID: sessionID, kind: .setCompletion(setID: setID, isDone: true)),
            guaranteed: true
        )
    }

    func extendRest() {
        let seconds = 15
        guard let sessionID = state?.sessionID,
              reconciler.extendRest(seconds: seconds, now: now()) else { return }
        state = reconciler.state
        scheduleRestHapticIfNeeded()
        haptics.playClick()
        sendCommand(
            WatchWorkoutCommand(sessionID: sessionID, kind: .extendRest(seconds: seconds)),
            guaranteed: false
        )
    }

    func skipRest() {
        guard let sessionID = state?.sessionID,
              reconciler.skipRest() else { return }
        state = reconciler.state
        cancelRestHaptic()
        haptics.playClick()
        sendCommand(
            WatchWorkoutCommand(sessionID: sessionID, kind: .skipRest),
            guaranteed: true
        )
    }

    func startHold() {
        guard let current = state, let setID = current.setID else { return }
        haptics.playHoldStarted()
        sendCommand(
            WatchWorkoutCommand(sessionID: current.sessionID, kind: .startHold(setID: setID)),
            guaranteed: true
        )
    }

    func stopHold() {
        guard let current = state, let setID = current.hold.setID ?? current.setID else { return }
        let startDate = current.hold.holdStartDate ?? now()
        let elapsed = max(1, Int(floor(now().timeIntervalSince(startDate))))
        cancelHoldHaptic()
        haptics.playSuccess()
        sendCommand(
            WatchWorkoutCommand(sessionID: current.sessionID, kind: .stopHold(setID: setID, elapsedSeconds: elapsed)),
            guaranteed: true
        )
    }

    func confirmEndSession() {
        guard !isFinishingSession, let current = state else { return }
        isFinishingSession = true
        showEndConfirmation = false
        Task { [weak self] in
            guard let self else { return }
            let savedHealth = await self.healthSession.finish(
                sessionID: current.sessionID,
                workoutName: current.workoutName
            )
            self.sendCommand(
                WatchWorkoutCommand(
                    sessionID: current.sessionID,
                    kind: .endSession(recordedHealthWorkout: savedHealth)
                ),
                guaranteed: true
            )
            self.cancelTimers()
            self.startedHealthSessionID = nil
            self.isFinishingSession = false
            self.selectedPage = 1
            self.reconciler.apply(.ended(sessionID: current.sessionID, discarded: false))
            self.state = nil
        }
    }

    func handleIncomingData(_ data: Data) {
        do {
            let message = try codec.decode(data)
            guard case .envelope(let envelope) = message else { return }
            applyEnvelope(envelope)
        } catch {
            logger.error("Could not decode watch envelope: \(error.localizedDescription)")
        }
    }

    private func applyEnvelope(_ envelope: WatchWorkoutEnvelope) {
        switch envelope {
        case .active(let incoming):
            guard reconciler.apply(.active(incoming)) else { return }
            let previousID = state?.sessionID
            state = reconciler.state
            if previousID != incoming.sessionID {
                selectedPage = 1
                crownField = .reps
            }
            scheduleRestHapticIfNeeded()
            scheduleHoldHapticIfNeeded()
            startHealthSessionIfNeeded(for: incoming)

        case .ended(let sessionID, let discarded):
            guard reconciler.apply(.ended(sessionID: sessionID, discarded: discarded)) else { return }
            let workoutName = state?.workoutName ?? appName
            cancelTimers()
            startedHealthSessionID = nil
            selectedPage = 1
            state = nil
            Task { [weak self] in
                guard let self else { return }
                if discarded {
                    await self.healthSession.discard()
                } else if self.healthSession.isRunning {
                    _ = await self.healthSession.finish(sessionID: sessionID, workoutName: workoutName)
                }
            }
        }
    }

    private func startHealthSessionIfNeeded(for workout: WatchWorkoutState) {
        guard startedHealthSessionID != workout.sessionID else { return }
        startedHealthSessionID = workout.sessionID
        let activityType = workout.activityType
        let sessionID = workout.sessionID
        Task { [weak self] in
            guard let self else { return }
            let started = await self.healthSession.startIfAuthorized(activityType: activityType)
            if started {
                self.sendCommand(
                    WatchWorkoutCommand(sessionID: sessionID, kind: .healthSessionActive(sessionID: sessionID)),
                    guaranteed: true
                )
            }
        }
    }

    private func sendCommand(_ command: WatchWorkoutCommand, guaranteed: Bool) {
        let data: Data
        do {
            data = try codec.encode(.command(command))
        } catch {
            logger.error("Could not encode watch command: \(error.localizedDescription)")
            return
        }

        Task { [weak self] in
            guard let self else { return }
            let sentViaHealth = await self.healthSession.send(data)
            if !sentViaHealth {
                self.connectivity.send(data, guaranteed: guaranteed)
            }
        }
    }

    private func scheduleRestHapticIfNeeded() {
        let deadline = state?.restDeadline
        guard deadline != scheduledRestDeadline else { return }
        cancelRestHaptic()
        guard let deadline else { return }
        let remaining = deadline.timeIntervalSince(now())
        guard remaining > 0 else { return }
        scheduledRestDeadline = deadline
        restHapticTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(remaining))
            } catch {
                return
            }
            guard !Task.isCancelled, let self, self.scheduledRestDeadline == deadline else { return }
            self.scheduledRestDeadline = nil
            self.haptics.playRestFinished()
        }
    }

    private func scheduleHoldHapticIfNeeded() {
        guard let hold = state?.hold, hold.phase != .idle, let startDate = hold.holdStartDate else {
            cancelHoldHaptic()
            return
        }
        guard startDate != scheduledHoldStart else { return }
        cancelHoldHaptic()
        scheduledHoldStart = startDate
        let targetDate = startDate.addingTimeInterval(TimeInterval(max(0, hold.targetSeconds)))
        holdHapticTask = Task { [weak self] in
            let prepDelay = startDate.timeIntervalSince(self?.now() ?? Date.now)
            if prepDelay > 0 {
                do { try await Task.sleep(for: .seconds(prepDelay)) } catch { return }
                guard !Task.isCancelled, let self, self.scheduledHoldStart == startDate else { return }
                self.haptics.playHoldStarted()
            }
            if hold.targetSeconds > 0 {
                let targetDelay = targetDate.timeIntervalSince(self?.now() ?? Date.now)
                if targetDelay > 0 {
                    do { try await Task.sleep(for: .seconds(targetDelay)) } catch { return }
                    guard !Task.isCancelled, let self, self.scheduledHoldStart == startDate else { return }
                    self.haptics.playHoldTargetReached()
                }
            }
        }
    }

    private func cancelTimers() {
        cancelRestHaptic()
        cancelHoldHaptic()
    }

    private func cancelRestHaptic() {
        restHapticTask?.cancel()
        restHapticTask = nil
        scheduledRestDeadline = nil
    }

    private func cancelHoldHaptic() {
        holdHapticTask?.cancel()
        holdHapticTask = nil
        scheduledHoldStart = nil
    }
}
