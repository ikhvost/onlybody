import Foundation

extension ActiveWorkoutViewModel {
    func beginWatchSync() {
        integrations.watchSync?.setCommandHandler { [weak self] command in
            self?.handleWatchCommand(command)
        }
        if hasStarted && !isComplete && !isDiscarded {
            integrations.watchSync?.requestWatchWorkoutLaunch(activityType: integrations.healthActivityType)
            publishWatchState()
        }
    }

    func endWatchSync(discarded: Bool) {
        integrations.watchSync?.publish(.ended(sessionID: sessionID, discarded: discarded))
        integrations.watchSync?.setCommandHandler(nil)
    }

    var showsWeight: Bool {
        currentItem.map { showsWeight(for: $0) } ?? integrations.alwaysShowsWeight
    }

    func showsWeight(for item: WorkoutItemSnapshot) -> Bool {
        if integrations.alwaysShowsWeight || revealedWeightExercises.contains(item.id) {
            return true
        }
        guard let previous = previousPerformance(for: item) else {
            return false
        }
        return previous.setWeightsKg?.contains(where: { $0 > 0 }) == true || (previous.weightKg ?? 0) > 0
    }

    func watchWorkoutState() -> WatchWorkoutState {
        let item = currentItem ?? items.first { $0.id == currentItemID } ?? items.first
        let setIndex = item.map { firstIncompleteSet(for: $0) ?? max(0, $0.sets - 1) } ?? 0
        let setID = item.map { WorkoutSetID(itemID: $0.id, index: setIndex) }
        let draft = setID.map { row($0) } ?? WorkoutSetDraft(reps: 0)
        let locale = preferences.appLanguage.resolvedLocale
        let exerciseName = item?.exercise.map { String($0.displayName(locale: locale).prefix(100)) } ?? ""

        let holdPhase: WatchHoldPhase
        switch holdTimer.phase {
        case .idle: holdPhase = .idle
        case .preparing: holdPhase = .preparing
        case .holding: holdPhase = .holding
        }
        let holdState = WatchHoldState(
            phase: holdPhase,
            targetSeconds: holdTimer.targetSeconds,
            holdStartDate: holdTimer.holdStartDate,
            setID: holdTimer.targetSetID
        )

        return WatchWorkoutState(
            revision: watchStateRevision,
            sessionID: sessionID,
            workoutName: workoutName,
            startedAt: startedAt ?? time.now,
            activityType: integrations.healthActivityType,
            isComplete: isComplete,
            allSetsCompleted: allSetsCompleted,
            exerciseName: exerciseName,
            setID: setID,
            setNumber: item == nil ? 0 : setIndex + 1,
            totalSets: item?.sets ?? 0,
            isCurrentSetDone: draft.isDone,
            reps: draft.reps,
            weightKg: draft.weightKg,
            showsWeight: item.map { showsWeight(for: $0) } ?? integrations.alwaysShowsWeight,
            weightUnit: preferences.weightUnit,
            isTimed: item?.isTimed == true,
            hold: holdState,
            restStartedAt: restStartedAt,
            restDeadline: restTimer.deadline,
            languageIdentifier: preferences.appLanguage.locale?.identifier
        )
    }

    func publishWatchState() {
        guard hasStarted, !isComplete, !isDiscarded, let watchSync = integrations.watchSync else { return }
        watchStateRevision &+= 1
        watchSync.publish(.active(watchWorkoutState()))
    }

    func previousPerformance(for item: WorkoutItemSnapshot) -> SessionItemSnapshot? {
        guard let name = item.exercise?.name, let previous = previousPerformances[name], !previous.isEmpty else { return nil }
        let occurrence = previousOccurrence[item.id] ?? 0
        return previous[min(occurrence, previous.count - 1)]
    }

    func handleWatchCommand(_ command: WatchWorkoutCommand) {
        guard hasStarted, command.sessionID == sessionID, watchCommandDeduplicator.markIfNew(command.id) else {
            return
        }
        switch command.kind {
        case .setCompletion(let setID, let isDone):
            applyRemoteSetCompletion(isDone, for: setID)
        case .updateReps(let setID, let reps):
            applyRemoteReps(reps, for: setID)
        case .updateWeightKg(let setID, let weightKg):
            applyRemoteWeightKg(weightKg, for: setID)
        case .extendRest(let seconds):
            applyRemoteExtendRest(seconds: seconds)
        case .skipRest:
            if canEdit { skipRest() }
        case .startHold, .stopHold, .healthSessionActive, .endSession:
            applyRemoteHoldOrLifecycleCommand(command.kind)
        }
    }

    private func applyRemoteHoldOrLifecycleCommand(_ kind: WatchWorkoutCommandKind) {
        switch kind {
        case .startHold(let setID):
            applyRemoteStartHold(for: setID)
        case .stopHold(let setID, let elapsedSeconds):
            applyRemoteStopHold(elapsedSeconds: elapsedSeconds, for: setID)
        case .healthSessionActive:
            watchRecordedHealthWorkout = true
        case .endSession(let recordedHealthWorkout):
            applyRemoteEndSession(recordedHealthWorkout: recordedHealthWorkout)
        case .setCompletion, .updateReps, .updateWeightKg, .extendRest, .skipRest:
            break
        }
    }

    private func applyRemoteSetCompletion(_ isDone: Bool, for setID: WorkoutSetID) {
        guard canEdit, contains(setID), row(setID).isDone != isDone else {
            publishWatchState()
            return
        }
        toggleSet(setID)
    }

    private func applyRemoteExtendRest(seconds: Int) {
        guard canEdit, restTimer.isActive, seconds > 0 else {
            publishWatchState()
            return
        }
        restTimer.add(seconds: seconds)
        if let deadline = restTimer.deadline {
            restAlerts.setDeadline(deadline)
        }
        checkpoint()
        publishActivity()
    }

    private func applyRemoteStartHold(for setID: WorkoutSetID) {
        guard canEdit, contains(setID), !row(setID).isDone else {
            publishWatchState()
            return
        }
        showExercise(setID.itemID)
        startHoldTimer()
        publishWatchState()
    }

    private func applyRemoteStopHold(elapsedSeconds: Int, for setID: WorkoutSetID) {
        guard canEdit, contains(setID) else {
            publishWatchState()
            return
        }
        if holdTimer.isActive {
            holdTimer.cancel()
        }
        commitHoldSeconds(elapsedSeconds, for: setID)
        if !row(setID).isDone {
            toggleSet(setID)
        } else {
            checkpoint()
            publishWatchState()
        }
    }

    private func applyRemoteEndSession(recordedHealthWorkout: Bool) {
        if recordedHealthWorkout {
            watchRecordedHealthWorkout = true
        }
        Task { [weak self] in
            await self?.endSession()
        }
    }

    private func applyRemoteReps(_ reps: Int, for setID: WorkoutSetID) {
        guard canEdit, contains(setID) else { return }
        var draft = row(setID)
        draft.reps = max(0, reps)
        draft.repsInput = nil
        draft.invalidReps = false
        rows[setID] = draft
        checkpoint()
        publishWatchState()
    }

    private func applyRemoteWeightKg(_ weightKg: Double, for setID: WorkoutSetID) {
        guard canEdit, contains(setID) else { return }
        let clamped = max(0, weightKg)
        var draft = row(setID)
        draft.weightKg = clamped
        draft.weightInput = nil
        draft.invalidWeight = false
        rows[setID] = draft
        if clamped > 0 {
            revealedWeightExercises.insert(setID.itemID)
        }
        checkpoint()
        publishWatchState()
    }
}
