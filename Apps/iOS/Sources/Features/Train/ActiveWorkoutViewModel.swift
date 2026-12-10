import Foundation
import Observation

@MainActor
@Observable
final class ActiveWorkoutViewModel {
    private let workoutsRepository: any WorkoutRepository
    private let sessionsRepository: any SessionRepository
    private let exercisesRepository: (any ExerciseRepository)?
    let preferences: WorkoutPreferences
    private let alwaysShowsWeight: Bool
    private let time: any WorkoutTimeSource
    let restAlerts: WorkoutRestAlerts
    private let liveActivity: (any WorkoutLiveActivity)?
    let healthWorkouts: (any HealthWorkoutClient)?
    let healthActivityType: HealthWorkoutActivityType
    private var restOrigin: WorkoutSetID?
    private var restStartedAt: Date?
    private let initialElapsedSeconds: Int
    private(set) var startedAt: Date?
    private var finishedAt: Date?
    private var hasLoaded = false
    private var isDiscarded = false
    private(set) var sessionID = UUID()
    private let activeWorkouts: (any ActiveWorkoutRepository)?
    private let recovery: ActiveWorkoutSnapshot?
    private(set) var checkpointTask: Task<Void, Never>?
    private var recoverySaveFailed = false
    var recoveryErrorMessage: String? { recoverySaveFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotSaveSession) : nil }
    private var elapsedTask: Task<Void, Never>?
    var rows: [WorkoutSetID: WorkoutSetDraft] = [:]
    // Sparse presentation tombstones preserve row identity without allocating every planned set.
    private var removedSetOrdinals: [UUID: [UInt64]] = [:]
    private var numberEditingOriginals: [WorkoutSetField: WorkoutSetDraft] = [:]
    private var previousPerformances: [String: [SessionItemSnapshot]] = [:]
    private var allPriorSessions: [SessionSnapshot] = []
    private var previousOccurrence: [UUID: Int] = [:]
    private var historyLoadFailed = false
    var historyErrorMessage: String? { historyLoadFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotLoadExerciseHistory) : nil }
    private var revealedWeightExercises: Set<UUID> = []
    private var defaultRestSeconds = 45

    let workoutId: UUID
    let restTimer: RestTimer
    let holdTimer: HoldTimer
    let productBrand: ProductBrand
    let productDisplayName: String
    var weightUnit: WeightUnit { preferences.weightUnit }
    private(set) var completionSummary: WorkoutCompletionSummary?
    private(set) var workoutName = ""
    private(set) var items: [WorkoutItemSnapshot] = []
    private(set) var currentItemID: UUID?
    private(set) var viewedItemID: UUID?
    private(set) var hasStarted = false
    private(set) var showsExerciseList = true
    private(set) var isComplete = false
    private(set) var isLoading = false
    private(set) var elapsedSeconds = 0
    private(set) var saveState: SessionSaveState = .idle
    private(set) var saveTask: Task<Void, Never>?
    private var errorResource: LocalizedStringResource?
    var errorMessage: String? { errorResource.map { preferences.appLanguage.resolvedLocale.string($0) } }
    private(set) var allExercises: [ExerciseSnapshot] = []
    private(set) var isLoadingExercises = false
    private var replacementLoadFailed = false
    var replacementError: String? { replacementLoadFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotLoadExercises) : nil }
    private(set) var holdStartCueCount = 0
    private(set) var holdTargetCueCount = 0
    var holdTargetOverrides: [UUID: Int] = [:]

    var currentItem: WorkoutItemSnapshot? { items.first { $0.id == viewedItemID } }
    var muscleSummary: WorkoutMuscleSummary { WorkoutMuscleSummaryCalculator().calculate(items: items) }
    var currentExerciseIndex: Int { items.firstIndex { $0.id == viewedItemID } ?? 0 }
    var currentExerciseName: String { currentItem?.exercise?.name ?? "" }
    var currentSetsTotal: Int { currentItem?.sets ?? 0 }
    var currentTargetReps: Int { currentItem?.targetReps ?? 0 }
    var currentSetIndex: Int {
        guard let item = currentItem else { return 0 }
        return firstIncompleteSet(for: item) ?? max(0, item.sets - 1)
    }
    var currentKey: WorkoutSetID { WorkoutSetID(itemID: viewedItemID ?? workoutId, index: currentSetIndex) }
    var completedSets: [WorkoutSetID: Int] { rows.filter { $0.value.isDone }.mapValues(\.reps) }
    var completedSetCount: Int { rows.values.filter(\.isDone).count }
    var completedSetsForCurrent: Int { completedCount(for: viewedItemID) }
    var allSetsCompleted: Bool { !items.isEmpty && items.allSatisfy { completedCount(for: $0.id) == $0.sets } }
    var hasInvalidNumbers: Bool { rows.values.contains { $0.invalidReps || $0.invalidWeight } }
    var canClose: Bool { saveState == .saved || saveState == .noCompletedSets }
    var canEdit: Bool { !isComplete && !isDiscarded && saveState == .idle }
    var keepsScreenAwake: Bool { preferences.keepsScreenAwake && hasStarted && !isComplete && !isDiscarded }
    var canAddSet: Bool {
        hasStarted && canEdit && !hasInvalidNumbers && currentSetsTotal > 0 && currentSetsTotal < Int.max
    }
    /// Protects completed results and keeps at least one set in each exercise.
    func canRemoveSet(_ id: WorkoutSetID) -> Bool {
        guard hasStarted, canEdit, contains(id), let item = items.first(where: { $0.id == id.itemID }),
              item.sets > 1 else { return false }
        return !row(id).isDone
    }

    /// Captures identity state by value so SwiftUI can diff old and new collections safely.
    var setPresentations: LazyMapCollection<Range<Int>, ActiveWorkoutSetPresentation> {
        let itemID = viewedItemID ?? workoutId
        let removed = removedSetOrdinals[itemID] ?? []
        return (0..<max(0, currentSetsTotal)).lazy.map {
            ActiveWorkoutSetPresentation(setID: WorkoutSetID(itemID: itemID, index: $0), removedOrdinals: removed)
        }
    }

    func setPresentation(_ id: WorkoutSetID) -> ActiveWorkoutSetPresentation {
        ActiveWorkoutSetPresentation(setID: id, removedOrdinals: removedSetOrdinals[id.itemID] ?? [])
    }
    var showsWeight: Bool {
        if alwaysShowsWeight || viewedItemID.map({ revealedWeightExercises.contains($0) }) == true { return true }
        guard let previous = currentItem.flatMap({ previousPerformance(for: $0) }) else { return false }
        return previous.setWeightsKg?.contains(where: { $0 > 0 }) == true || (previous.weightKg ?? 0) > 0
    }
    var isRestActive: Bool { restTimer.isActive }
    var remainingRestSeconds: Int { restTimer.remainingSeconds }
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

    func suspend() { checkpoint() }
    var weightUnitSymbol: String { preferences.weightUnit.rawValue }
    var currentWeight: Double { row(currentKey).weightKg }
    var displayedWeight: Double { preferences.weightUnit.value(fromKilograms: currentWeight) }
    var currentDisplayReps: Int { row(currentKey).reps }

    init(
        workouts: any WorkoutRepository, sessions: any SessionRepository, workoutId: UUID,
        exercises: (any ExerciseRepository)? = nil,
        time: any WorkoutTimeSource = SystemWorkoutTimeSource(), preferences: WorkoutPreferences = WorkoutPreferences(),
        alwaysShowsWeight: Bool = false, reviewedWorkout: WorkoutSnapshot? = nil,
        restAlerts: WorkoutRestAlerts? = nil, liveActivity: (any WorkoutLiveActivity)? = nil,
        activeWorkouts: (any ActiveWorkoutRepository)? = nil, recovery: ActiveWorkoutSnapshot? = nil,
        healthWorkouts: (any HealthWorkoutClient)? = nil,
        healthActivityType: HealthWorkoutActivityType = .functionalStrengthTraining,
        productBrand: ProductBrand = .onlyBody, productDisplayName: String = "OnlyBody",
        initialElapsedSeconds: Int = 0
    ) {
        self.initialElapsedSeconds = max(0, initialElapsedSeconds)
        self.activeWorkouts = activeWorkouts
        self.recovery = recovery
        self.reviewedWorkout = reviewedWorkout ?? recovery?.workout
        self.workoutsRepository = workouts
        self.sessionsRepository = sessions
        self.exercisesRepository = exercises
        self.workoutId = workoutId
        self.time = time
        self.preferences = preferences
        self.alwaysShowsWeight = alwaysShowsWeight
        self.restAlerts = restAlerts ?? WorkoutRestAlerts(time: time, isEnabled: { preferences.isTimerSoundEnabled })
        self.liveActivity = liveActivity
        self.healthWorkouts = healthWorkouts
        self.healthActivityType = healthActivityType
        self.productBrand = productBrand
        self.productDisplayName = productDisplayName
        self.restTimer = RestTimer(time: time)
        self.holdTimer = HoldTimer(time: time)
        restTimer.onFinished = { [weak self] in self?.restDidFinish() }
        holdTimer.onHoldStarted = { [weak self] in self?.holdStartCueCount += 1 }
        holdTimer.onTargetReached = { [weak self] in self?.holdDidReachTarget() }
    }

    private let reviewedWorkout: WorkoutSnapshot?
    var smartConfiguration: SmartWorkoutConfiguration? { reviewedWorkout?.smartSettings?.configuration }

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
            guard let workout = reviewedWorkout ?? storedWorkout else {
                errorResource = .uiWorkoutNotFound
                return
            }
            workoutName = workout.name
            items = workout.items.sorted { $0.order < $1.order }
            let savedRests = Set(workout.items.map(\.restSeconds))
            defaultRestSeconds = workout.restSeconds ?? (savedRests.count == 1 ? savedRests.first ?? 45 : 45)
            var occurrences: [String: Int] = [:]
            for item in items {
                let name = item.exercise?.name ?? ""
                previousOccurrence[item.id] = occurrences[name, default: 0]
                occurrences[name, default: 0] += 1
            }
            guard !items.isEmpty else { errorResource = .uiWorkoutHasNoExercises; return }
            viewedItemID = items.first?.id
            await loadPreviousPerformances()
            hasLoaded = true
            if reviewedWorkout != nil { beginSession() }
        } catch { errorResource = .uiCouldNotLoadWorkout }
    }

    func beginSession() {
        defer { checkpoint() }
        guard hasLoaded, !hasStarted, canEdit else { return }
        hasStarted = true
        currentItemID = items.first?.id
        viewedItemID = currentItemID
        showsExerciseList = false
        startedAt = time.now.addingTimeInterval(-TimeInterval(initialElapsedSeconds))
        elapsedSeconds = initialElapsedSeconds
        startElapsedTimer()
        liveActivity?.start(sessionID: sessionID, workoutName: workoutName, state: activityState())
        restAlerts.prepare()
    }

    func showExercise(_ id: UUID) {
        defer { checkpoint() }
        endNumberEditing()
        guard canEdit, !hasInvalidNumbers, items.contains(where: { $0.id == id }) else { return }
        if viewedItemID != id { cancelHoldTimer() }
        viewedItemID = id
        showsExerciseList = false
    }

    func showList() {
        defer { checkpoint() }
        endNumberEditing()
        guard !hasInvalidNumbers else { return }
        cancelHoldTimer()
        showsExerciseList = true
    }

    func resume() { if let currentItemID { showExercise(currentItemID) } }

    func row(_ id: WorkoutSetID) -> WorkoutSetDraft {
        if let edited = rows[id] { return edited }
        guard let item = items.first(where: { $0.id == id.itemID }) else { return WorkoutSetDraft(reps: 0) }
        guard let previous = previousPerformance(for: item), !previous.setReps.isEmpty else {
            return WorkoutSetDraft(reps: item.targetReps)
        }
        let index = min(max(0, id.index), previous.setReps.count - 1)
        let reps = smartConfiguration == nil ? previous.setReps[index] : item.targetReps
        let weightKg = previous.weightForSet(at: index) ?? previous.weightKg ?? 0
        return WorkoutSetDraft(reps: reps, weightKg: weightKg)
    }

    /// Retrying history loading changes only untouched rows; edits and completion stay in `rows`.
    func loadPreviousPerformances() async {
        do {
            let loaded = try await sessionsRepository.allSessions()
            allPriorSessions = loaded
            previousPerformances = LatestExercisePerformances().items(in: loaded)
            historyLoadFailed = false
        } catch {
            historyLoadFailed = true
        }
    }

    private func previousPerformance(for item: WorkoutItemSnapshot) -> SessionItemSnapshot? {
        guard let name = item.exercise?.name, let previous = previousPerformances[name], !previous.isEmpty else { return nil }
        let occurrence = previousOccurrence[item.id] ?? 0
        return previous[min(occurrence, previous.count - 1)]
    }

    func repsText(for id: WorkoutSetID) -> String { row(id).repsInput ?? String(row(id).reps) }
    func weightText(for id: WorkoutSetID) -> String {
        row(id).weightInput ?? preferences.weightUnit.value(fromKilograms: row(id).weightKg)
            .formatted(.number.precision(.fractionLength(0...2)).grouping(.never))
    }

    /// Clears a valid field once per focus session, retaining its exact original value.
    func beginNumberEditing(_ field: WorkoutSetField) {
        let id = field.setID
        guard canEdit, contains(id), numberEditingOriginals[field] == nil else { return }
        var draft = row(id)
        numberEditingOriginals[field] = draft
        switch field {
        case .reps:
            if !draft.invalidReps { draft.repsInput = "" }
        case .weight:
            if !draft.invalidWeight { draft.weightInput = "" }
        }
        rows[id] = draft
    }

    /// Restores empty input on blur; valid replacements and nonempty errors are retained.
    func endNumberEditing(_ field: WorkoutSetField) {
        defer { checkpoint() }
        guard let original = numberEditingOriginals.removeValue(forKey: field),
              var draft = rows[field.setID] else { return }
        switch field {
        case .reps:
            if draft.repsInput == "" {
                draft.reps = original.reps
                draft.repsInput = nil
                draft.invalidReps = false
            }
        case .weight:
            if draft.weightInput == "" {
                draft.weightKg = original.weightKg
                draft.weightInput = nil
                draft.invalidWeight = false
            }
        }
        rows[field.setID] = draft
    }

    func endNumberEditing() {
        for field in Array(numberEditingOriginals.keys) { endNumberEditing(field) }
    }

    func enterReps(_ text: String, for id: WorkoutSetID? = nil) {
        defer { checkpoint() }
        let key = id ?? currentKey
        guard canEdit, contains(key) else { return }
        var draft = row(key)
        draft.repsInput = text
        if text.isEmpty, let original = numberEditingOriginals[.reps(key)] {
            draft.reps = original.reps
            draft.invalidReps = false
        } else if let value = WorkoutNumberParser().integer(text, minimum: 0) {
            draft.reps = value
            draft.invalidReps = false
        } else { draft.invalidReps = true }
        rows[key] = draft
    }

    func enterWeight(_ text: String, for id: WorkoutSetID? = nil, locale: Locale = .current) {
        defer { checkpoint() }
        let key = id ?? currentKey
        guard canEdit, contains(key) else { return }
        var draft = row(key)
        draft.weightInput = text
        if text.isEmpty, let original = numberEditingOriginals[.weight(key)] {
            draft.weightKg = original.weightKg
            draft.invalidWeight = false
        } else if let value = WorkoutNumberParser().weight(text, locale: locale) {
            draft.weightKg = preferences.weightUnit.kilograms(from: value)
            draft.invalidWeight = false
        } else { draft.invalidWeight = true }
        rows[key] = draft
        revealedWeightExercises.insert(key.itemID)
    }

    func revealWeight() {
        if let viewedItemID { revealedWeightExercises.insert(viewedItemID) }
        checkpoint()
    }

    /// Extends only this session, copying committed numbers without completion or input state.
    @discardableResult
    func addSet() -> WorkoutSetID? {
        defer { checkpoint() }
        endNumberEditing()
        guard canAddSet, let index = items.firstIndex(where: { $0.id == viewedItemID }) else { return nil }
        let item = items[index]
        let previous = row(WorkoutSetID(itemID: item.id, index: item.sets - 1))
        let added = WorkoutSetID(itemID: item.id, index: item.sets)
        items[index].sets += 1
        rows[added] = WorkoutSetDraft(reps: previous.reps, weightKg: previous.weightKg)
        if currentItemID == nil { currentItemID = item.id }
        showsExerciseList = false
        publishActivity()
        return added
    }

    /// Removes one unfinished set while retaining the values and identity of every surviving row.
    func removeSet(_ id: WorkoutSetID) {
        defer { checkpoint() }
        endNumberEditing()
        guard canRemoveSet(id), let index = items.firstIndex(where: { $0.id == id.itemID }) else { return }
        if holdTimer.targetSetID?.itemID == id.itemID { cancelHoldTimer() }
        let item = items[index]
        // Untouched history defaults depend on position. Freeze only the finite changing prefix;
        // beyond it, the repeated last performance (or target reps) is identical after shifting.
        if let previous = previousPerformance(for: item) {
            let end = min(item.sets, previous.setReps.count)
            if id.index + 1 < end {
                for sourceIndex in (id.index + 1)..<end {
                    let source = WorkoutSetID(itemID: item.id, index: sourceIndex)
                    if rows[source] == nil { rows[source] = row(source) }
                }
            }
        }
        let removedOrdinal = setPresentation(id).ordinal
        removedSetOrdinals[id.itemID, default: []].append(removedOrdinal)
        removedSetOrdinals[id.itemID]?.sort()
        var shifted = rows.filter { $0.key.itemID != item.id || $0.key.index < id.index }
        for (key, value) in rows where key.itemID == item.id && key.index > id.index {
            shifted[WorkoutSetID(itemID: key.itemID, index: key.index - 1)] = value
        }
        rows = shifted
        if let origin = restOrigin, origin.itemID == id.itemID, origin.index > id.index {
            restOrigin = WorkoutSetID(itemID: origin.itemID, index: origin.index - 1)
        }
        items[index].sets -= 1
        if currentItemID == item.id, completedCount(for: item.id) == items[index].sets {
            advance(after: item.id, keepingViewedExercise: true)
        }
        if allSetsCompleted { cancelRest() }
        publishActivity()
    }

    func completedCount(for id: UUID?) -> Int { rows.filter { $0.key.itemID == id && $0.value.isDone }.count }
    func canReplace(_ id: UUID) -> Bool { canEdit && completedCount(for: id) == 0 }
    var canAddExercise: Bool { hasLoaded && canEdit && !hasInvalidNumbers }

    func canRemoveExercise(_ id: UUID) -> Bool {
        canEdit && items.count > 1 && items.contains(where: { $0.id == id }) && completedCount(for: id) == 0
    }

    @discardableResult
    func addExercise(_ exercise: ExerciseSnapshot) -> WorkoutItemSnapshot? {
        defer { checkpoint() }
        endNumberEditing()
        guard canAddExercise else { return nil }
        let item = WorkoutItemSnapshot(order: items.count, sets: 3, targetReps: exercise.measurement.defaultTarget,
                                       restSeconds: defaultRestSeconds, exercise: exercise)
        previousOccurrence[item.id] = items.filter { $0.exercise?.name == exercise.name }.count
        items.append(item)
        if hasStarted, currentItemID == nil { currentItemID = item.id }
        publishActivity()
        return item
    }

    func removeExercise(_ id: UUID) {
        defer { checkpoint() }
        endNumberEditing()
        guard canRemoveExercise(id), !hasInvalidNumbers,
              let index = items.firstIndex(where: { $0.id == id }) else { return }
        if holdTimer.targetSetID?.itemID == id { cancelHoldTimer() }
        items.remove(at: index)
        for position in items.indices { items[position].order = position }
        rows = rows.filter { $0.key.itemID != id }
        removedSetOrdinals.removeValue(forKey: id)
        previousOccurrence.removeValue(forKey: id)
        revealedWeightExercises.remove(id)
        holdTargetOverrides.removeValue(forKey: id)
        if hasStarted && currentItemID == id {
            let order = Array(items.dropFirst(index)) + Array(items.prefix(index))
            currentItemID = order.first { completedCount(for: $0.id) < $0.sets }?.id
        }
        if viewedItemID == id {
            viewedItemID = currentItemID ?? items[min(index, items.count - 1)].id
        }
        if restOrigin?.itemID == id || allSetsCompleted { cancelRest() }
        publishActivity()
    }

    func moveExercise(_ id: UUID, to targetID: UUID) {
        defer { checkpoint() }
        guard canEdit, !hasInvalidNumbers, let from = items.firstIndex(where: { $0.id == id }),
              let to = items.firstIndex(where: { $0.id == targetID }), from != to else { return }
        items.insert(items.remove(at: from), at: to)
        for index in items.indices { items[index].order = index }
    }

    func replaceExercise(_ id: UUID, with exercise: ExerciseSnapshot) {
        defer { checkpoint() }
        endNumberEditing()
        guard canReplace(id), !hasInvalidNumbers, let index = items.firstIndex(where: { $0.id == id }) else { return }
        if holdTimer.targetSetID?.itemID == id { cancelHoldTimer() }
        if items[index].exercise?.measurement != exercise.measurement {
            items[index].targetReps = exercise.measurement.defaultTarget
        }
        items[index].exercise = exercise
        previousOccurrence[id] = 0
        rows = rows.filter { $0.key.itemID != id }
        revealedWeightExercises.remove(id)
        holdTargetOverrides.removeValue(forKey: id)
        publishActivity()
    }

    func loadReplacementExercises() async {
        guard !isLoadingExercises else { return }
        isLoadingExercises = true
        replacementLoadFailed = false
        defer { isLoadingExercises = false }
        do { allExercises = try await exercisesRepository?.allExercises() ?? [] } catch { replacementLoadFailed = true }
    }

    func toggleSet(_ id: WorkoutSetID) {
        defer { checkpoint() }
        endNumberEditing()
        guard hasStarted, canEdit, !hasInvalidNumbers, contains(id),
              let item = items.first(where: { $0.id == id.itemID }) else { return }
        if holdTimer.targetSetID == id { cancelHoldTimer() }
        var draft = row(id)
        draft.isDone.toggle()
        rows[id] = draft
        if draft.isDone {
            if currentItemID == id.itemID, completedCount(for: item.id) == item.sets { advance(after: item.id) }
            if allSetsCompleted {
                cancelRest()
                showsExerciseList = true
            } else {
                startRest(after: id, seconds: item.restSeconds)
            }
        } else if restOrigin == id {
            cancelRest()
        }
        if currentItemID == nil, !allSetsCompleted { currentItemID = items.first { completedCount(for: $0.id) < $0.sets }?.id }
        publishActivity()
    }

    private func startRest(after id: WorkoutSetID, seconds: Int) {
        restTimer.start(seconds: seconds)
        restOrigin = restTimer.isActive ? id : nil
        restStartedAt = restTimer.deadline?.addingTimeInterval(-TimeInterval(seconds))
        restAlerts.setDeadline(restTimer.deadline)
    }

    func cancelRest() {
        restTimer.skip()
        restOrigin = nil
        restStartedAt = nil
        restAlerts.setDeadline(nil)
    }

    private func restDidFinish() {
        defer { checkpoint() }
        restStartedAt = nil
        restAlerts.restDidFinish()
        publishActivity()
    }

    func firstIncompleteSet(for item: WorkoutItemSnapshot) -> Int? {
        guard item.sets > 0 else { return nil }
        return (0..<item.sets).first { rows[WorkoutSetID(itemID: item.id, index: $0)]?.isDone != true }
    }

    private func activityState() -> WorkoutActivityState {
        let item = items.first { $0.id == currentItemID }
        let setNumber = item.flatMap { firstIncompleteSet(for: $0) }.map { $0 + 1 }
        let name = item?.exercise.map { exercise in
            String(exercise.displayName(locale: preferences.appLanguage.resolvedLocale).prefix(100))
        }
        return WorkoutActivityState(
            exerciseName: name, setNumber: setNumber, totalSets: item?.sets, allSetsCompleted: allSetsCompleted,
            restStartedAt: restStartedAt, restDeadline: restTimer.deadline, startedAt: startedAt,
            languageIdentifier: preferences.appLanguage.locale?.identifier
        )
    }

    func publishActivity() {
        guard hasStarted, canEdit, let liveActivity else { return }
        liveActivity.update(activityState())
    }

    private func advance(after id: UUID, keepingViewedExercise: Bool = false) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let order = Array(items.dropFirst(index + 1)) + Array(items.prefix(index))
        currentItemID = order.first { completedCount(for: $0.id) < $0.sets }?.id
        if let currentItemID, !keepingViewedExercise { viewedItemID = currentItemID }
    }

    func contains(_ id: WorkoutSetID) -> Bool {
        items.contains { $0.id == id.itemID && id.index >= 0 && id.index < $0.sets }
    }

    func buildSessionItems() -> [SessionItemSnapshot] {
        items.enumerated().map { index, item in
            let completed = rows.filter { $0.key.itemID == item.id && $0.value.isDone }.sorted { $0.key.index < $1.key.index }
            return SessionItemSnapshot(order: index, exerciseName: item.exercise?.name ?? "", plannedSets: item.sets,
                                       plannedReps: item.targetReps, setReps: completed.map { $0.value.reps },
                                       weightKg: completed.last?.value.weightKg ?? 0,
                                       setWeightsKg: completed.map { $0.value.weightKg })
        }
    }

    func cleanup() {
        endNumberEditing()
        elapsedTask?.cancel()
        cancelHoldTimer()
        if hasStarted {
            cancelRest()
            liveActivity?.end()
        }
        // saveTask intentionally not cancelled — in-flight save must complete.
    }

    /// Ends an active session without writing to history. Already-started saves cannot be discarded.
    @discardableResult
    func discardSession() async -> Bool {
        guard !isComplete, saveState == .idle, !isDiscarded else { return false }
        isDiscarded = true
        cancelHoldTimer()
        await checkpointTask?.value
        do { try await activeWorkouts?.clear() } catch {
            isDiscarded = false
            recoverySaveFailed = true
            return false
        }
        finishTiming()
        cleanup()
        return true
    }

    func endSession() async {
        endNumberEditing()
        guard hasStarted, !items.isEmpty, !isDiscarded, !hasInvalidNumbers else { return }
        isComplete = true
        finishTiming()
        refreshCompletionSummary()
        cancelHoldTimer()
        cancelRest()
        liveActivity?.end()
        checkpoint()
        beginSave()
        await saveTask?.value
    }

    func retrySave() async {
        await endSession()
    }

    private func beginSave() {
        guard !isDiscarded, saveState != .saving, saveState != .saved, saveState != .noCompletedSets else { return }
        saveState = .saving
        guard !completedSets.isEmpty else {
            saveTask = Task { [self] in
                await checkpointTask?.value
                do {
                    try await activeWorkouts?.clear()
                    saveState = .noCompletedSets
                } catch {
                    saveState = .failed
                    errorResource = .uiCouldNotSaveSession
                }
            }
            return
        }
        errorResource = nil
        saveTask = Task { [self] in await saveSession() }
    }

    private func saveSession() async {
        var session = SessionSnapshot()
        session.id = sessionID
        session.date = finishedAt ?? time.now
        session.durationSeconds = elapsedSeconds

        session.workoutName = workoutName
        session.items = buildSessionItems()

        do {
            await checkpointTask?.value
            if allPriorSessions.isEmpty, let loaded = try? await sessionsRepository.allSessions() {
                allPriorSessions = loaded
                refreshCompletionSummary()
            }
            try await sessionsRepository.save(session)
            try await activeWorkouts?.clear()
            saveState = .saved
            await syncSessionToAppleHealth(session)
        } catch {
            saveState = .failed
            errorResource = .uiCouldNotSaveSession
        }
    }

    private func finishTiming() {
        if finishedAt == nil { finishedAt = time.now }
        if let startedAt, let finishedAt {
            elapsedSeconds = max(0, Int(finishedAt.timeIntervalSince(startedAt)))
        }
        elapsedTask?.cancel()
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

    /// Queues immutable checkpoints in order, so an older write cannot replace newer progress.
    func checkpoint() {
        guard let activeWorkouts, let startedAt, !isDiscarded, saveState == .idle || saveState == .failed else { return }
        var workout = reviewedWorkout ?? WorkoutSnapshot(id: workoutId)
        workout.name = workoutName
        workout.restSeconds = defaultRestSeconds
        workout.items = items
        var savedRows = rows
        for (id, var row) in savedRows {
            if row.repsInput == "" { row.repsInput = nil }
            if row.weightInput == "" { row.weightInput = nil }
            savedRows[id] = row
        }
        let snapshot = ActiveWorkoutSnapshot(
            sessionID: sessionID, workout: workout, startedAt: startedAt, finishedAt: finishedAt,
            currentItemID: currentItemID, viewedItemID: viewedItemID, showsExerciseList: showsExerciseList,
            rows: savedRows, previousPerformances: previousPerformances, previousOccurrence: previousOccurrence,
            revealedWeightExercises: revealedWeightExercises, restOrigin: restOrigin,
            restStartedAt: restStartedAt, restDeadline: restTimer.deadline,
            holdTargetOverrides: holdTargetOverrides.isEmpty ? nil : holdTargetOverrides
        )
        let previous = checkpointTask
        checkpointTask = Task { [self] in
            await previous?.value
            do {
                try await activeWorkouts.save(snapshot)
                recoverySaveFailed = false
            } catch { recoverySaveFailed = true }
        }
    }

    private func restore(_ snapshot: ActiveWorkoutSnapshot) {
        sessionID = snapshot.sessionID
        workoutName = snapshot.workout.name
        items = snapshot.workout.items
        let savedRests = Set(snapshot.workout.items.map(\.restSeconds))
        defaultRestSeconds = snapshot.workout.restSeconds ?? (savedRests.count == 1 ? savedRests.first ?? 45 : 45)
        startedAt = snapshot.startedAt
        finishedAt = snapshot.finishedAt
        currentItemID = snapshot.currentItemID
        viewedItemID = snapshot.viewedItemID
        showsExerciseList = snapshot.showsExerciseList
        rows = snapshot.rows
        previousPerformances = snapshot.previousPerformances
        previousOccurrence = snapshot.previousOccurrence
        revealedWeightExercises = snapshot.revealedWeightExercises
        holdTargetOverrides = snapshot.holdTargetOverrides ?? [:]
        hasLoaded = true
        hasStarted = true
        isComplete = finishedAt != nil
        elapsedSeconds = max(0, Int((finishedAt ?? time.now).timeIntervalSince(snapshot.startedAt)))
        if isComplete { refreshCompletionSummary() }
        guard !isComplete else { return }
        if let deadline = snapshot.restDeadline, deadline > time.now {
            restOrigin = snapshot.restOrigin
            restStartedAt = snapshot.restStartedAt
            restTimer.restore(deadline: deadline)
            restAlerts.setDeadline(deadline)
        }
        startElapsedTimer()
        liveActivity?.start(sessionID: sessionID, workoutName: workoutName, state: activityState())
    }

    private func refreshCompletionSummary() {
        completionSummary = WorkoutCompletionSummaryCalculator().calculate(WorkoutCompletionSummaryInput(
            sessionID: sessionID, workoutName: workoutName, finishedAt: finishedAt ?? time.now,
            durationSeconds: elapsedSeconds, items: items, completedRows: rows, priorSessions: allPriorSessions,
            weeklyStreakGoal: preferences.weeklyStreakGoal
        ))
    }

    func holdDidReachTarget() {
        holdTargetCueCount += 1
        restAlerts.playImmediateCue()
    }
}
