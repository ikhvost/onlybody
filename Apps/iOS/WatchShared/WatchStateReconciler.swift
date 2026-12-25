import Foundation

/// Applies authoritative iPhone revisions and optimistic wrist edits without stale overwrites.
nonisolated struct WatchStateReconciler: Sendable {
    private(set) var state: WatchWorkoutState?
    private(set) var lastAppliedRevision: UInt64 = 0
    private(set) var lastSessionID: UUID?

    @discardableResult
    mutating func apply(_ envelope: WatchWorkoutEnvelope) -> Bool {
        switch envelope {
        case .active(let incoming):
            if incoming.sessionID != lastSessionID {
                lastSessionID = incoming.sessionID
                lastAppliedRevision = incoming.revision
                state = incoming
                return true
            }
            guard incoming.revision >= lastAppliedRevision else {
                return false
            }
            lastAppliedRevision = incoming.revision
            state = incoming
            return true

        case .ended(let sessionID, _):
            guard sessionID == lastSessionID || state?.sessionID == sessionID else {
                return false
            }
            lastSessionID = nil
            lastAppliedRevision = 0
            state = nil
            return true
        }
    }

    mutating func stepReps(increasing: Bool) -> (setID: WorkoutSetID, reps: Int)? {
        guard var current = state, !current.isComplete, !current.isTimed, let setID = current.setID else {
            return nil
        }
        let next = max(0, current.reps + (increasing ? 1 : -1))
        current.reps = next
        state = current
        return (setID: setID, reps: next)
    }

    mutating func stepWeight(increasing: Bool) -> (setID: WorkoutSetID, weightKg: Double)? {
        guard var current = state, !current.isComplete, current.showsWeight, let setID = current.setID else {
            return nil
        }
        let next = current.weightUnit.stepping(kilograms: current.weightKg, increasing: increasing)
        current.weightKg = next
        state = current
        return (setID: setID, weightKg: next)
    }

    mutating func completeCurrentSet() -> WorkoutSetID? {
        guard var current = state, !current.isComplete, !current.isCurrentSetDone, let setID = current.setID else {
            return nil
        }
        current.isCurrentSetDone = true
        state = current
        return setID
    }

    mutating func extendRest(seconds: Int, now: Date) -> Bool {
        guard seconds > 0, var current = state, let deadline = current.restDeadline, deadline > now else {
            return false
        }
        current.restDeadline = deadline.addingTimeInterval(TimeInterval(seconds))
        state = current
        return true
    }

    mutating func skipRest() -> Bool {
        guard var current = state, current.restDeadline != nil else {
            return false
        }
        current.restStartedAt = nil
        current.restDeadline = nil
        state = current
        return true
    }
}
