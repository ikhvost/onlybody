import Foundation
import Observation

@MainActor
@Observable
final class ActiveWorkoutViewModel {
    private let workoutsRepository: any WorkoutRepository
    private let sessionsRepository: any SessionRepository
    let exercisesRepository: (any ExerciseRepository)?
    let preferences: WorkoutPreferences
    let alwaysShowsWeight: Bool
    let time: any WorkoutTimeSource
    let smartVariants: (any SmartDailyVariantRepository)?
    let smartEquipmentMode: SmartEquipmentMode
    let restAlerts: WorkoutRestAlerts
    let liveActivity: (any WorkoutLiveActivity)?
    let watchSync: (any WatchWorkoutSyncClient)?
    let healthWorkouts: (any HealthWorkoutClient)?
    let healthActivityType: HealthWorkoutActivityType
    let workoutId: UUID
    let restTimer: RestTimer
    let holdTimer: HoldTimer
    let productBrand: ProductBrand
    let productDisplayName: String

    private let reviewedWorkout: WorkoutSnapshot?
    private var loadedWorkout: WorkoutSnapshot?
    private let recovery: ActiveWorkoutSnapshot?
    private let initialElapsedSeconds: Int
    private let persistence: ActiveWorkoutPersistence
    var sessionState = ActiveWorkoutSessionState()

    var watchStateRevision: UInt64 = 0
    var watchRecordedHealthWorkout = false
    var watchCommandDeduplicator = WatchCommandDeduplicator()
    var restStartedAt: Date?
    private(set) var startedAt: Date?
    private var finishedAt: Date?
    private var hasLoaded = false
    var isDiscarded = false
    private(set) var sessionID = UUID()
    private var elapsedTask: Task<Void, Never>?
    private var allPriorSessions: [SessionSnapshot] = []
    private var historyLoadFailed = false
    private var errorResource: LocalizedStringResource?
    private var replacementLoadFailed = false

    private(set) var completionSummary: WorkoutCompletionSummary?
    private(set) var isComplete = false
    private(set) var isLoading = false
    private(set) var elapsedSeconds = 0
    private(set) var allExercises: [ExerciseSnapshot] = []
    private(set) var isLoadingExercises = false
    private(set) var hasStarted = false
    private(set) var holdStartCueCount = 0
    private(set) var holdTargetCueCount = 0

    // MARK: - Forwarded Session State & Persistence

    var rows: [WorkoutSetID: WorkoutSetDraft] {
        get { sessionState.rows }
        set { sessionState.rows = newValue }
    }
    var previousPerformances: [String: [SessionItemSnapshot]] {
        get { sessionState.previousPerformances }
        set { sessionState.previousPerformances = newValue }
    }
    var previousOccurrence: [UUID: Int] {
        get { sessionState.previousOccurrence }
        set { sessionState.previousOccurrence = newValue }
    }
    var revealedWeightExercises: Set<UUID> {
        get { sessionState.revealedWeightExercises }
        set { sessionState.revealedWeightExercises = newValue }
    }
    var holdTargetOverrides: [UUID: Int] {
        get { sessionState.holdTargetOverrides }
        set { sessionState.holdTargetOverrides = newValue }
    }
    var workoutName: String { sessionState.workoutName }
    var items: [WorkoutItemSnapshot] { sessionState.items }
    var currentItemID: UUID? { sessionState.currentItemID }
    var viewedItemID: UUID? { sessionState.viewedItemID }
    var showsExerciseList: Bool { sessionState.showsExerciseList }
    var checkpointTask: Task<Void, Never>? { persistence.checkpointTask }
    var saveTask: Task<Void, Never>? { persistence.saveTask }
    var saveState: SessionSaveState { persistence.saveState }
    var canClose: Bool { persistence.canClose }

    var recoveryErrorMessage: String? {
        persistence.recoverySaveFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotSaveSession) : nil
    }
    var historyErrorMessage: String? {
        historyLoadFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotLoadExerciseHistory) : nil
    }
    var errorMessage: String? { errorResource.map { preferences.appLanguage.resolvedLocale.string($0) } }
    var replacementError: String? {
        replacementLoadFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotLoadExercises) : nil
    }

    var weightUnit: WeightUnit { preferences.weightUnit }
    var weightUnitSymbol: String { preferences.weightUnit.rawValue }
    var smartConfiguration: SmartWorkoutConfiguration? { loadedWorkout?.smartSettings?.configuration }
    var currentItem: WorkoutItemSnapshot? { sessionState.currentItem }
    var muscleSummary: WorkoutMuscleSummary { sessionState.muscleSummary }
    var currentExerciseIndex: Int { sessionState.currentExerciseIndex }
    var currentExerciseName: String { sessionState.currentExerciseName }
    var currentSetsTotal: Int { sessionState.currentSetsTotal }
    var currentTargetReps: Int { sessionState.currentTargetReps }
    var currentSetIndex: Int { sessionState.currentSetIndex }
    var currentKey: WorkoutSetID { sessionState.currentKey(fallbackWorkoutID: workoutId) }
    var completedSets: [WorkoutSetID: Int] { sessionState.completedSets }
    var completedSetCount: Int { sessionState.completedSetCount }
    var completedSetsForCurrent: Int { sessionState.completedSetsForCurrent }
    var allSetsCompleted: Bool { sessionState.allSetsCompleted }
    var hasInvalidNumbers: Bool { sessionState.hasInvalidNumbers }
    var canEdit: Bool { !isComplete && !isDiscarded && saveState == .idle }
    var keepsScreenAwake: Bool { preferences.keepsScreenAwake && hasStarted && !isComplete && !isDiscarded }
    var canAddSet: Bool { hasStarted && canEdit && !hasInvalidNumbers && currentSetsTotal > 0 && currentSetsTotal < Int.max }
    var canAddExercise: Bool { hasLoaded && canEdit && !hasInvalidNumbers }
    var isRestActive: Bool { restTimer.isActive }
    var remainingRestSeconds: Int { restTimer.remainingSeconds }
    var currentWeight: Double { row(currentKey).weightKg }
    var displayedWeight: Double { preferences.weightUnit.value(fromKilograms: currentWeight) }
    var currentDisplayReps: Int { row(currentKey).reps }

    /// Captures identity state by value so SwiftUI can diff old and new collections safely.
    var setPresentations: LazyMapCollection<Range<Int>, ActiveWorkoutSetPresentation> {
        sessionState.setPresentations(fallbackWorkoutID: workoutId)
    }

    func setPresentation(_ id: WorkoutSetID) -> ActiveWorkoutSetPresentation { sessionState.setPresentation(id) }
    func canRemoveSet(_ id: WorkoutSetID) -> Bool { sessionState.canRemoveSet(id, hasStarted: hasStarted, canEdit: canEdit) }
    func completedCount(for id: UUID?) -> Int { sessionState.completedCount(for: id) }
    func canReplace(_ id: UUID) -> Bool { sessionState.canReplace(id, canEdit: canEdit) }
    func canRemoveExercise(_ id: UUID) -> Bool { sessionState.canRemoveExercise(id, canEdit: canEdit) }
    func firstIncompleteSet(for item: WorkoutItemSnapshot) -> Int? { sessionState.firstIncompleteSet(for: item) }
    func contains(_ id: WorkoutSetID) -> Bool { sessionState.contains(id) }
    func row(_ id: WorkoutSetID) -> WorkoutSetDraft { sessionState.row(id) }
    func buildSessionItems() -> [SessionItemSnapshot] { sessionState.buildSessionItems() }

    init(
        workouts: any WorkoutRepository,
        sessions: any SessionRepository,
        workoutId: UUID,
        time: any WorkoutTimeSource = SystemWorkoutTimeSource(),
        preferences: WorkoutPreferences = WorkoutPreferences(),
        reviewedWorkout: WorkoutSnapshot? = nil,
        recovery: ActiveWorkoutSnapshot? = nil,
        initialElapsedSeconds: Int = 0,
        integrations: ActiveWorkoutIntegrations = ActiveWorkoutIntegrations()
    ) {
        self.workoutsRepository = workouts
        self.sessionsRepository = sessions
        self.workoutId = workoutId
        self.time = time
        self.preferences = preferences
        self.reviewedWorkout = reviewedWorkout
        self.recovery = recovery
        self.loadedWorkout = reviewedWorkout ?? recovery?.workout
        self.initialElapsedSeconds = max(0, initialElapsedSeconds)
        self.exercisesRepository = integrations.exercises
        self.alwaysShowsWeight = integrations.alwaysShowsWeight
        self.smartVariants = integrations.smartVariants
        self.smartEquipmentMode = integrations.smartEquipmentMode
        self.restAlerts = integrations.restAlerts ?? WorkoutRestAlerts(time: time, isEnabled: { preferences.isTimerSoundEnabled })
        self.liveActivity = integrations.liveActivity
        self.watchSync = integrations.watchSync
        self.healthWorkouts = integrations.healthWorkouts
        self.healthActivityType = integrations.healthActivityType
        self.productBrand = integrations.productBrand
        self.productDisplayName = integrations.productDisplayName
        self.persistence = ActiveWorkoutPersistence(sessionsRepository: sessions, activeWorkouts: integrations.activeWorkouts)
        self.restTimer = RestTimer(time: time)
        self.holdTimer = HoldTimer(time: time)
        restTimer.onFinished = { [weak self] in self?.restDidFinish() }
        holdTimer.onHoldStarted = { [weak self] in self?.holdStartCueCount += 1 }
        holdTimer.onTargetReached = { [weak self] in self?.holdDidReachTarget() }
    }

    convenience init(
        workouts: any WorkoutRepository, sessions: any SessionRepository, workoutId: UUID,
        exercises: (any ExerciseRepository)? = nil,
        time: any WorkoutTimeSource = SystemWorkoutTimeSource(), preferences: WorkoutPreferences = WorkoutPreferences(),
        alwaysShowsWeight: Bool = false, reviewedWorkout: WorkoutSnapshot? = nil,
        restAlerts: WorkoutRestAlerts? = nil, liveActivity: (any WorkoutLiveActivity)? = nil,
        watchSync: (any WatchWorkoutSyncClient)? = nil,
        activeWorkouts: (any ActiveWorkoutRepository)? = nil, recovery: ActiveWorkoutSnapshot? = nil,
        healthWorkouts: (any HealthWorkoutClient)? = nil,
        healthActivityType: HealthWorkoutActivityType = .functionalStrengthTraining,
        productBrand: ProductBrand = .onlyBody, productDisplayName: String = "OnlyBody",
        initialElapsedSeconds: Int = 0,
        smartVariants: (any SmartDailyVariantRepository)? = nil,
        smartEquipmentMode: SmartEquipmentMode = .confirmed
    ) {
        self.init(
            workouts: workouts, sessions: sessions, workoutId: workoutId, time: time, preferences: preferences,
            reviewedWorkout: reviewedWorkout, recovery: recovery, initialElapsedSeconds: initialElapsedSeconds,
            integrations: ActiveWorkoutIntegrations(
                exercises: exercises, restAlerts: restAlerts, liveActivity: liveActivity, watchSync: watchSync,
                activeWorkouts: activeWorkouts, healthWorkouts: healthWorkouts, healthActivityType: healthActivityType,
                smartVariants: smartVariants, smartEquipmentMode: smartEquipmentMode,
                productBrand: productBrand, productDisplayName: productDisplayName, alwaysShowsWeight: alwaysShowsWeight
            )
        )
    }

    // MARK: - Loading & Lifecycle

    func load() async {
        guard !isLoading, !hasLoaded else { return }
        isLoading = true
        errorResource = nil
        defer { isLoading = false }
        if let recovery {
            restore(recovery)
            if isComplete { await retrySave() }
            return
        }
        do {
            let storedWorkout = reviewedWorkout == nil ? try await workoutsRepository.workout(by: workoutId) : nil
            guard let baseWorkout = reviewedWorkout ?? storedWorkout else {
                errorResource = .uiWorkoutNotFound
                return
            }
            let workout = reviewedWorkout == nil ? try await resolveSmartDailyWorkoutIfNeeded(baseWorkout) : baseWorkout
            loadedWorkout = workout
            sessionState.populate(from: workout)
            guard !items.isEmpty else { errorResource = .uiWorkoutHasNoExercises; return }
            await loadPreviousPerformances()
            hasLoaded = true
            if reviewedWorkout != nil { beginSession() }
        } catch { errorResource = .uiCouldNotLoadWorkout }
    }

    func beginSession() {
        defer { checkpoint() }
        guard hasLoaded, !hasStarted, canEdit else { return }
        hasStarted = true
        sessionState.beginSession()
        startedAt = time.now.addingTimeInterval(-TimeInterval(initialElapsedSeconds))
        elapsedSeconds = initialElapsedSeconds
        startElapsedTimer()
        liveActivity?.start(sessionID: sessionID, workoutName: workoutName, state: activityState())
        restAlerts.prepare()
        beginWatchSync()
    }

    func showExercise(_ id: UUID) {
        defer { checkpoint() }
        guard canEdit else { sessionState.endNumberEditing(); return }
        if sessionState.showExercise(id) { cancelHoldTimer() }
        publishWatchState()
    }

    func showList() {
        defer { checkpoint() }
        if sessionState.showList() { cancelHoldTimer() }
    }

    func resume() { if let currentItemID { showExercise(currentItemID) } }

    /// Retrying history loading changes only untouched rows; edits and completion stay in `rows`.
    func loadPreviousPerformances() async {
        do {
            let loaded = try await sessionsRepository.allSessions()
            allPriorSessions = loaded
            sessionState.previousPerformances = LatestExercisePerformances().items(in: loaded)
            historyLoadFailed = false
        } catch {
            historyLoadFailed = true
        }
    }

    func loadReplacementExercises() async {
        guard !isLoadingExercises else { return }
        isLoadingExercises = true
        replacementLoadFailed = false
        defer { isLoadingExercises = false }
        do { allExercises = try await exercisesRepository?.allExercises() ?? [] } catch { replacementLoadFailed = true }
    }

    // MARK: - Input & Editing

    func repsText(for id: WorkoutSetID) -> String { row(id).repsInput ?? String(row(id).reps) }

    func weightText(for id: WorkoutSetID) -> String {
        row(id).weightInput ?? preferences.weightUnit.value(fromKilograms: row(id).weightKg)
            .formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }

    func beginNumberEditing(_ field: WorkoutSetField) {
        guard canEdit else { return }
        sessionState.beginNumberEditing(field)
    }

    func endNumberEditing(_ field: WorkoutSetField) {
        defer { checkpoint() }
        sessionState.endNumberEditing(field)
    }

    func endNumberEditing() {
        defer { checkpoint() }
        sessionState.endNumberEditing()
    }

    func enterReps(_ text: String, for id: WorkoutSetID? = nil) {
        defer { checkpoint() }
        guard canEdit, sessionState.enterReps(text, for: id ?? currentKey) else { return }
        publishWatchState()
    }

    func enterWeight(_ text: String, for id: WorkoutSetID? = nil, locale: Locale = .current) {
        defer { checkpoint() }
        guard canEdit, sessionState.enterWeight(text, for: id ?? currentKey, unit: preferences.weightUnit, locale: locale) else { return }
        publishWatchState()
    }

    func revealWeight() {
        sessionState.revealCurrentWeight()
        checkpoint()
        publishWatchState()
    }

    // MARK: - Sets & Exercises

    @discardableResult
    func addSet() -> WorkoutSetID? {
        defer { checkpoint() }
        guard canAddSet, let added = sessionState.addSet() else {
            sessionState.endNumberEditing()
            return nil
        }
        publishActivity()
        return added
    }

    func removeSet(_ id: WorkoutSetID) {
        defer { checkpoint() }
        if holdTimer.targetSetID?.itemID == id.itemID, canRemoveSet(id) { cancelHoldTimer() }
        guard sessionState.removeSet(id, hasStarted: hasStarted, canEdit: canEdit) else { return }
        if allSetsCompleted { cancelRest() }
        publishActivity()
    }

    @discardableResult
    func addExercise(_ exercise: ExerciseSnapshot) -> WorkoutItemSnapshot? {
        defer { checkpoint() }
        guard canAddExercise, let item = sessionState.addExercise(exercise, hasStarted: hasStarted) else {
            sessionState.endNumberEditing()
            return nil
        }
        publishActivity()
        return item
    }

    func removeExercise(_ id: UUID) {
        defer { checkpoint() }
        if holdTimer.targetSetID?.itemID == id, canRemoveExercise(id), !hasInvalidNumbers { cancelHoldTimer() }
        guard sessionState.removeExercise(id, hasStarted: hasStarted, canEdit: canEdit) else { return }
        if sessionState.restOrigin?.itemID == id || allSetsCompleted { cancelRest() }
        publishActivity()
    }

    func moveExercise(_ id: UUID, to targetID: UUID) {
        defer { checkpoint() }
        guard canEdit, sessionState.moveExercise(id, to: targetID) else { return }
        publishWatchState()
    }

    func replaceExercise(_ id: UUID, with exercise: ExerciseSnapshot) {
        defer { checkpoint() }
        if holdTimer.targetSetID?.itemID == id, canReplace(id), !hasInvalidNumbers { cancelHoldTimer() }
        guard sessionState.replaceExercise(id, with: exercise, canEdit: canEdit) else { return }
        publishActivity()
    }

    func toggleSet(_ id: WorkoutSetID) {
        defer { checkpoint() }
        guard hasStarted, canEdit else { sessionState.endNumberEditing(); return }
        if holdTimer.targetSetID == id, !hasInvalidNumbers, contains(id) { cancelHoldTimer() }
        switch sessionState.toggleSet(id) {
        case .ignored:
            return
        case .completedAll:
            cancelRest()
        case .completedStartRest(let seconds):
            startRest(after: id, seconds: seconds)
        case .uncheckedCancelRest:
            cancelRest()
        case .unchecked:
            break
        }
        publishActivity()
    }

    // MARK: - Timers & Alerts

    func extendRest() {
        defer { checkpoint() }
        restTimer.add(seconds: 15)
        guard let deadline = restTimer.deadline else { return }
        restAlerts.setDeadline(deadline)
        publishActivity()
    }

    func skipRest() {
        defer { checkpoint() }
        cancelRest()
        publishActivity()
    }

    func synchronizeRest() {
        restTimer.synchronize()
        holdTimer.synchronize()
        if let startedAt, !isComplete { elapsedSeconds = max(0, Int(time.now.timeIntervalSince(startedAt))) }
    }

    func cancelRest() {
        restTimer.skip()
        sessionState.restOrigin = nil
        restStartedAt = nil
        restAlerts.setDeadline(nil)
    }

    func suspend() { checkpoint() }

    func holdDidReachTarget() {
        holdTargetCueCount += 1
        restAlerts.playImmediateCue()
    }

    private func startRest(after id: WorkoutSetID, seconds: Int) {
        restTimer.start(seconds: seconds)
        sessionState.restOrigin = restTimer.isActive ? id : nil
        restStartedAt = restTimer.deadline?.addingTimeInterval(-TimeInterval(seconds))
        restAlerts.setDeadline(restTimer.deadline)
    }

    private func restDidFinish() {
        defer { checkpoint() }
        restStartedAt = nil
        restAlerts.restDidFinish()
        publishActivity()
    }

    private func startElapsedTimer() {
        elapsedTask?.cancel()
        elapsedTask = Task { [weak self, time] in
            while !Task.isCancelled {
                do { try await time.sleep(for: .seconds(1)) } catch { return }
                guard !Task.isCancelled, let self, let startedAt else { return }
                elapsedSeconds = max(0, Int(time.now.timeIntervalSince(startedAt)))
            }
        }
    }

    private func finishTiming() {
        if finishedAt == nil { finishedAt = time.now }
        if let startedAt, let finishedAt { elapsedSeconds = max(0, Int(finishedAt.timeIntervalSince(startedAt))) }
        elapsedTask?.cancel()
    }

    // MARK: - Persistence & Completion

    func cleanup() {
        sessionState.endNumberEditing()
        elapsedTask?.cancel()
        cancelHoldTimer()
        if hasStarted {
            cancelRest()
            liveActivity?.end()
            endWatchSync(discarded: isDiscarded)
        }
    }

    /// Ends an active session without writing to history. Already-started saves cannot be discarded.
    @discardableResult
    func discardSession() async -> Bool {
        guard !isComplete, saveState == .idle, !isDiscarded else { return false }
        isDiscarded = true
        cancelHoldTimer()
        guard await persistence.clearForDiscard() else {
            isDiscarded = false
            return false
        }
        finishTiming()
        cleanup()
        return true
    }

    func endSession() async {
        sessionState.endNumberEditing()
        guard hasStarted, !items.isEmpty, !isDiscarded, !hasInvalidNumbers else { return }
        isComplete = true
        finishTiming()
        refreshCompletionSummary()
        cancelHoldTimer()
        cancelRest()
        liveActivity?.end()
        endWatchSync(discarded: false)
        checkpoint()
        errorResource = nil
        let sessionToSave: SessionSnapshot?
        if completedSets.isEmpty {
            sessionToSave = nil
        } else {
            var session = SessionSnapshot()
            session.id = sessionID
            session.date = finishedAt ?? time.now
            session.durationSeconds = elapsedSeconds
            session.workoutName = workoutName
            session.items = buildSessionItems()
            sessionToSave = session
        }
        persistence.beginSave(
            session: sessionToSave,
            ensurePriorSessions: { [weak self] in
                guard let self, allPriorSessions.isEmpty,
                      let loaded = try? await sessionsRepository.allSessions() else { return }
                allPriorSessions = loaded
                refreshCompletionSummary()
            },
            onSaved: { [weak self] session in await self?.syncSessionToAppleHealth(session) },
            onFailure: { [weak self] in self?.errorResource = .uiCouldNotSaveSession }
        )
        await saveTask?.value
    }

    func retrySave() async { await endSession() }

    func checkpoint() {
        guard persistence.allowsCheckpoint, let startedAt, !isDiscarded else { return }
        var workout = loadedWorkout ?? WorkoutSnapshot(id: workoutId)
        workout.name = workoutName
        workout.restSeconds = sessionState.defaultRestSeconds
        workout.items = items
        let snapshot = ActiveWorkoutSnapshot(
            sessionID: sessionID, workout: workout, startedAt: startedAt, finishedAt: finishedAt,
            currentItemID: currentItemID, viewedItemID: viewedItemID, showsExerciseList: showsExerciseList,
            rows: sessionState.sanitizedRowsForCheckpoint(), previousPerformances: previousPerformances,
            previousOccurrence: previousOccurrence, revealedWeightExercises: revealedWeightExercises,
            restOrigin: sessionState.restOrigin, restStartedAt: restStartedAt, restDeadline: restTimer.deadline,
            holdTargetOverrides: holdTargetOverrides.isEmpty ? nil : holdTargetOverrides
        )
        persistence.enqueueCheckpoint(snapshot)
    }

    private func restore(_ snapshot: ActiveWorkoutSnapshot) {
        sessionID = snapshot.sessionID
        sessionState.restore(from: snapshot)
        startedAt = snapshot.startedAt
        finishedAt = snapshot.finishedAt
        hasLoaded = true
        hasStarted = true
        isComplete = finishedAt != nil
        elapsedSeconds = max(0, Int((finishedAt ?? time.now).timeIntervalSince(snapshot.startedAt)))
        if isComplete { refreshCompletionSummary() }
        guard !isComplete else { return }
        if let deadline = snapshot.restDeadline, deadline > time.now {
            sessionState.restOrigin = snapshot.restOrigin
            restStartedAt = snapshot.restStartedAt
            restTimer.restore(deadline: deadline)
            restAlerts.setDeadline(deadline)
        }
        startElapsedTimer()
        liveActivity?.start(sessionID: sessionID, workoutName: workoutName, state: activityState())
        beginWatchSync()
    }

    private func refreshCompletionSummary() {
        completionSummary = WorkoutCompletionSummaryCalculator().calculate(WorkoutCompletionSummaryInput(
            sessionID: sessionID, workoutName: workoutName, finishedAt: finishedAt ?? time.now,
            durationSeconds: elapsedSeconds, items: items, completedRows: rows, priorSessions: allPriorSessions,
            weeklyStreakGoal: preferences.weeklyStreakGoal
        ))
    }
}
