import Foundation

extension ActiveWorkoutViewModel {
    static let holdTargetStepSeconds = 5

    var isCurrentExerciseTimed: Bool { currentItem?.isTimed == true }
    var isHoldTimerActive: Bool { holdTimer.isActive }

    var canStartHoldTimer: Bool {
        hasStarted
            && canEdit
            && !hasInvalidNumbers
            && isCurrentExerciseTimed
            && !holdTimer.isActive
            && activeHoldSetID != nil
    }

    var holdTimerTargetSeconds: Int {
        viewedItemID.flatMap { holdTargetOverrides[$0] } ?? currentTargetReps
    }

    var canDecreaseHoldTarget: Bool {
        canStartHoldTimer && holdTimerTargetSeconds > 0
    }

    var canIncreaseHoldTarget: Bool {
        canStartHoldTimer && holdTimerTargetSeconds <= Int(Int32.max) - Self.holdTargetStepSeconds
    }

    var holdTimerSetNumber: Int? {
        activeHoldSetID.map { $0.index + 1 }
    }

    private var activeHoldSetID: WorkoutSetID? {
        guard let item = currentItem, let index = firstIncompleteSet(for: item) else { return nil }
        return WorkoutSetID(itemID: item.id, index: index)
    }

    func stepHoldTarget(increasing: Bool) {
        endNumberEditing()
        guard canStartHoldTimer, let itemID = viewedItemID else { return }
        let delta = increasing ? Self.holdTargetStepSeconds : -Self.holdTargetStepSeconds
        let next = max(0, min(Int(Int32.max), holdTimerTargetSeconds + delta))
        holdTargetOverrides[itemID] = next
        checkpoint()
        publishWatchState()
    }

    func startHoldTimer() {
        endNumberEditing()
        guard canStartHoldTimer, let setID = activeHoldSetID else { return }
        if restTimer.isActive {
            cancelRest()
            publishActivity()
            checkpoint()
        }
        holdTimer.start(setID: setID, targetSeconds: holdTimerTargetSeconds)
        publishWatchState()
    }

    func stopHoldTimer() {
        guard let result = holdTimer.stop() else { return }
        guard canEdit, contains(result.setID), !row(result.setID).isDone else { return }
        commitHoldSeconds(result.elapsedSeconds, for: result.setID)
        toggleSet(result.setID)
    }

    func cancelHoldTimer() {
        holdTimer.cancel()
    }

    func commitHoldSeconds(_ seconds: Int, for id: WorkoutSetID) {
        var draft = row(id)
        draft.reps = max(1, seconds)
        draft.repsInput = nil
        draft.invalidReps = false
        rows[id] = draft
    }
}
