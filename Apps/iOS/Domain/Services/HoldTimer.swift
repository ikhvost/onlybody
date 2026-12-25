import Foundation
import Observation

/// Stopwatch for isometric holds and timed carries with a 3-second preparation countdown.
@MainActor
@Observable
final class HoldTimer {
    static let defaultPreparationSeconds = 3

    private(set) var phase: HoldTimerPhase = .idle
    private(set) var targetSeconds = 0
    private(set) var hasReachedTarget = false
    private(set) var targetSetID: WorkoutSetID?

    var isActive: Bool { phase != .idle }
    var isPreparing: Bool {
        if case .preparing = phase { return true }
        return false
    }
    var isHolding: Bool {
        if case .holding = phase { return true }
        return false
    }
    var elapsedSeconds: Int {
        if case .holding(let seconds) = phase { return seconds }
        return 0
    }
    var preparationRemainingSeconds: Int {
        if case .preparing(let seconds) = phase { return seconds }
        return 0
    }

    private let time: any WorkoutTimeSource
    @ObservationIgnored var onHoldStarted: @MainActor () -> Void
    @ObservationIgnored var onTargetReached: @MainActor () -> Void
    private(set) var holdStartDate: Date?
    private var task: Task<Void, Never>?

    init(
        time: any WorkoutTimeSource = SystemWorkoutTimeSource(),
        onHoldStarted: @escaping @MainActor () -> Void = {},
        onTargetReached: @escaping @MainActor () -> Void = {}
    ) {
        self.time = time
        self.onHoldStarted = onHoldStarted
        self.onTargetReached = onTargetReached
    }

    func start(
        setID: WorkoutSetID,
        targetSeconds: Int,
        preparationSeconds: Int = defaultPreparationSeconds
    ) {
        cancel()
        targetSetID = setID
        self.targetSeconds = max(0, targetSeconds)
        hasReachedTarget = false

        let prep = max(0, preparationSeconds)
        holdStartDate = time.now.addingTimeInterval(TimeInterval(prep))
        phase = prep > 0 ? .preparing(remainingSeconds: prep) : .holding(elapsedSeconds: 0)

        task = Task { [weak self, time] in
            while !Task.isCancelled {
                do { try await time.sleep(for: .seconds(1)) } catch { return }
                guard !Task.isCancelled, let self else { return }
                synchronize()
            }
        }
    }

    /// Reconciles preparation countdown and hold elapsed seconds against wall/test time.
    func synchronize() {
        guard let holdStartDate else { return }
        let delta = time.now.timeIntervalSince(holdStartDate)
        if delta < 0 {
            phase = .preparing(remainingSeconds: max(1, Int(ceil(-delta))))
            return
        }

        let wasPreparing = isPreparing
        let elapsed = max(0, Int(floor(delta)))
        phase = .holding(elapsedSeconds: elapsed)
        if wasPreparing {
            onHoldStarted()
        }
        if !hasReachedTarget && targetSeconds > 0 && elapsed >= targetSeconds {
            hasReachedTarget = true
            onTargetReached()
        }
    }

    /// Stops an active hold and returns the recorded set and elapsed seconds (minimum 1s).
    func stop() -> (setID: WorkoutSetID, elapsedSeconds: Int)? {
        synchronize()
        guard case .holding(let elapsed) = phase, let setID = targetSetID else {
            cancel()
            return nil
        }
        cancel()
        return (setID: setID, elapsedSeconds: max(1, elapsed))
    }

    func cancel() {
        task?.cancel()
        task = nil
        holdStartDate = nil
        targetSetID = nil
        targetSeconds = 0
        hasReachedTarget = false
        phase = .idle
    }
}
