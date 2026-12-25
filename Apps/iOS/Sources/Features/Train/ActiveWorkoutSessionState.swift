import Foundation

/// Pure state and deterministic transitions for an in-progress workout session.
struct ActiveWorkoutSessionState {
    var workoutName = ""
    var defaultRestSeconds = 45
    var items: [WorkoutItemSnapshot] = []
    var rows: [WorkoutSetID: WorkoutSetDraft] = [:]
    // Sparse presentation tombstones preserve row identity without allocating every planned set.
    var removedSetOrdinals: [UUID: [UInt64]] = [:]
    var numberEditingOriginals: [WorkoutSetField: WorkoutSetDraft] = [:]
    var previousPerformances: [String: [SessionItemSnapshot]] = [:]
    var previousOccurrence: [UUID: Int] = [:]
    var revealedWeightExercises: Set<UUID> = []
    var currentItemID: UUID?
    var viewedItemID: UUID?
    var showsExerciseList = true
    var restOrigin: WorkoutSetID?
    var holdTargetOverrides: [UUID: Int] = [:]
    var usesTargetRepsForHistoryDefaults = false

    // MARK: - Queries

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

    func currentKey(fallbackWorkoutID: UUID) -> WorkoutSetID {
        WorkoutSetID(itemID: viewedItemID ?? fallbackWorkoutID, index: currentSetIndex)
    }

    var completedSets: [WorkoutSetID: Int] { rows.filter { $0.value.isDone }.mapValues(\.reps) }
    var completedSetCount: Int { rows.values.filter(\.isDone).count }
    var completedSetsForCurrent: Int { completedCount(for: viewedItemID) }
    var allSetsCompleted: Bool { !items.isEmpty && items.allSatisfy { completedCount(for: $0.id) == $0.sets } }
    var hasInvalidNumbers: Bool { rows.values.contains { $0.invalidReps || $0.invalidWeight } }

    func completedCount(for id: UUID?) -> Int {
        rows.filter { $0.key.itemID == id && $0.value.isDone }.count
    }

    func contains(_ id: WorkoutSetID) -> Bool {
        items.contains { $0.id == id.itemID && id.index >= 0 && id.index < $0.sets }
    }

    func firstIncompleteSet(for item: WorkoutItemSnapshot) -> Int? {
        guard item.sets > 0 else { return nil }
        return (0..<item.sets).first { rows[WorkoutSetID(itemID: item.id, index: $0)]?.isDone != true }
    }

    func previousPerformance(for item: WorkoutItemSnapshot) -> SessionItemSnapshot? {
        guard let name = item.exercise?.name, let previous = previousPerformances[name], !previous.isEmpty else { return nil }
        let occurrence = previousOccurrence[item.id] ?? 0
        return previous[min(occurrence, previous.count - 1)]
    }

    func showsWeight(for item: WorkoutItemSnapshot, alwaysShowsWeight: Bool) -> Bool {
        if alwaysShowsWeight || revealedWeightExercises.contains(item.id) {
            return true
        }
        guard let previous = previousPerformance(for: item) else {
            return false
        }
        return previous.setWeightsKg?.contains(where: { $0 > 0 }) == true || (previous.weightKg ?? 0) > 0
    }

    func row(_ id: WorkoutSetID) -> WorkoutSetDraft {
        if let edited = rows[id] { return edited }
        guard let item = items.first(where: { $0.id == id.itemID }) else { return WorkoutSetDraft(reps: 0) }
        guard let previous = previousPerformance(for: item), !previous.setReps.isEmpty else {
            return WorkoutSetDraft(reps: item.targetReps)
        }
        let index = min(max(0, id.index), previous.setReps.count - 1)
        let reps = usesTargetRepsForHistoryDefaults ? item.targetReps : previous.setReps[index]
        let weightKg = previous.weightForSet(at: index) ?? previous.weightKg ?? 0
        return WorkoutSetDraft(reps: reps, weightKg: weightKg)
    }

    func canRemoveSet(_ id: WorkoutSetID, hasStarted: Bool, canEdit: Bool) -> Bool {
        guard hasStarted, canEdit, contains(id), let item = items.first(where: { $0.id == id.itemID }),
              item.sets > 1 else { return false }
        return !row(id).isDone
    }

    func canReplace(_ id: UUID, canEdit: Bool) -> Bool { canEdit && completedCount(for: id) == 0 }

    func canRemoveExercise(_ id: UUID, canEdit: Bool) -> Bool {
        canEdit && items.count > 1 && items.contains(where: { $0.id == id }) && completedCount(for: id) == 0
    }

    func setPresentations(fallbackWorkoutID: UUID) -> LazyMapCollection<Range<Int>, ActiveWorkoutSetPresentation> {
        let itemID = viewedItemID ?? fallbackWorkoutID
        let removed = removedSetOrdinals[itemID] ?? []
        return (0..<max(0, currentSetsTotal)).lazy.map {
            ActiveWorkoutSetPresentation(setID: WorkoutSetID(itemID: itemID, index: $0), removedOrdinals: removed)
        }
    }

    func setPresentation(_ id: WorkoutSetID) -> ActiveWorkoutSetPresentation {
        ActiveWorkoutSetPresentation(setID: id, removedOrdinals: removedSetOrdinals[id.itemID] ?? [])
    }

    func sanitizedRowsForCheckpoint() -> [WorkoutSetID: WorkoutSetDraft] {
        var savedRows = rows
        for (id, var draft) in savedRows {
            if draft.repsInput == "" { draft.repsInput = nil }
            if draft.weightInput == "" { draft.weightInput = nil }
            savedRows[id] = draft
        }
        return savedRows
    }

    func buildSessionItems() -> [SessionItemSnapshot] {
        items.enumerated().map { index, item in
            let completed = rows.filter { $0.key.itemID == item.id && $0.value.isDone }.sorted { $0.key.index < $1.key.index }
            return SessionItemSnapshot(
                order: index,
                exerciseName: item.exercise?.name ?? "",
                plannedSets: item.sets,
                plannedReps: item.targetReps,
                setReps: completed.map { $0.value.reps },
                weightKg: completed.last?.value.weightKg ?? 0,
                setWeightsKg: completed.map { $0.value.weightKg }
            )
        }
    }

    // MARK: - Lifecycle & Navigation

    mutating func populate(from workout: WorkoutSnapshot) {
        workoutName = workout.name
        items = workout.items.sorted { $0.order < $1.order }
        let savedRests = Set(workout.items.map(\.restSeconds))
        defaultRestSeconds = workout.restSeconds ?? (savedRests.count == 1 ? savedRests.first ?? 45 : 45)
        usesTargetRepsForHistoryDefaults = workout.smartSettings?.configuration != nil
        var occurrences: [String: Int] = [:]
        previousOccurrence = [:]
        for item in items {
            let name = item.exercise?.name ?? ""
            previousOccurrence[item.id] = occurrences[name, default: 0]
            occurrences[name, default: 0] += 1
        }
        viewedItemID = items.first?.id
    }

    mutating func restore(from snapshot: ActiveWorkoutSnapshot) {
        workoutName = snapshot.workout.name
        items = snapshot.workout.items
        let savedRests = Set(snapshot.workout.items.map(\.restSeconds))
        defaultRestSeconds = snapshot.workout.restSeconds ?? (savedRests.count == 1 ? savedRests.first ?? 45 : 45)
        usesTargetRepsForHistoryDefaults = snapshot.workout.smartSettings?.configuration != nil
        currentItemID = snapshot.currentItemID
        viewedItemID = snapshot.viewedItemID
        showsExerciseList = snapshot.showsExerciseList
        rows = snapshot.rows
        previousPerformances = snapshot.previousPerformances
        previousOccurrence = snapshot.previousOccurrence
        revealedWeightExercises = snapshot.revealedWeightExercises
        holdTargetOverrides = snapshot.holdTargetOverrides ?? [:]
    }

    mutating func beginSession() {
        currentItemID = items.first?.id
        viewedItemID = currentItemID
        showsExerciseList = false
    }

    mutating func showExercise(_ id: UUID) -> Bool {
        endNumberEditing()
        guard !hasInvalidNumbers, items.contains(where: { $0.id == id }) else { return false }
        let changed = viewedItemID != id
        viewedItemID = id
        showsExerciseList = false
        return changed
    }

    mutating func showList() -> Bool {
        endNumberEditing()
        guard !hasInvalidNumbers else { return false }
        showsExerciseList = true
        return true
    }

    mutating func advance(after id: UUID, keepingViewedExercise: Bool = false) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let order = Array(items.dropFirst(index + 1)) + Array(items.prefix(index))
        currentItemID = order.first { completedCount(for: $0.id) < $0.sets }?.id
        if let currentItemID, !keepingViewedExercise { viewedItemID = currentItemID }
    }

    // MARK: - Number Editing

    /// Clears a valid field once per focus session, retaining its exact original value.
    mutating func beginNumberEditing(_ field: WorkoutSetField) {
        let id = field.setID
        guard contains(id), numberEditingOriginals[field] == nil else { return }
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
    mutating func endNumberEditing(_ field: WorkoutSetField) {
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

    mutating func endNumberEditing() {
        for field in Array(numberEditingOriginals.keys) { endNumberEditing(field) }
    }

    mutating func enterReps(_ text: String, for key: WorkoutSetID) -> Bool {
        guard contains(key) else { return false }
        var draft = row(key)
        draft.repsInput = text
        if text.isEmpty, let original = numberEditingOriginals[.reps(key)] {
            draft.reps = original.reps
            draft.invalidReps = false
        } else if let value = WorkoutNumberParser().integer(text, minimum: 0) {
            draft.reps = value
            draft.invalidReps = false
        } else {
            draft.invalidReps = true
        }
        rows[key] = draft
        return true
    }

    mutating func enterWeight(_ text: String, for key: WorkoutSetID, unit: WeightUnit, locale: Locale) -> Bool {
        guard contains(key) else { return false }
        var draft = row(key)
        draft.weightInput = text
        if text.isEmpty, let original = numberEditingOriginals[.weight(key)] {
            draft.weightKg = original.weightKg
            draft.invalidWeight = false
        } else if let value = WorkoutNumberParser().weight(text, locale: locale) {
            draft.weightKg = unit.kilograms(from: value)
            draft.invalidWeight = false
        } else {
            draft.invalidWeight = true
        }
        rows[key] = draft
        revealedWeightExercises.insert(key.itemID)
        return true
    }

    mutating func applyRemoteReps(_ reps: Int, for setID: WorkoutSetID) -> Bool {
        guard contains(setID) else { return false }
        var draft = row(setID)
        draft.reps = max(0, reps)
        draft.repsInput = nil
        draft.invalidReps = false
        rows[setID] = draft
        return true
    }

    mutating func applyRemoteWeightKg(_ weightKg: Double, for setID: WorkoutSetID) -> Bool {
        guard contains(setID) else { return false }
        let clamped = max(0, weightKg)
        var draft = row(setID)
        draft.weightKg = clamped
        draft.weightInput = nil
        draft.invalidWeight = false
        rows[setID] = draft
        if clamped > 0 { revealedWeightExercises.insert(setID.itemID) }
        return true
    }

    mutating func commitHoldSeconds(_ seconds: Int, for id: WorkoutSetID) {
        var draft = row(id)
        draft.reps = max(1, seconds)
        draft.repsInput = nil
        draft.invalidReps = false
        rows[id] = draft
    }

    mutating func revealCurrentWeight() {
        if let viewedItemID { revealedWeightExercises.insert(viewedItemID) }
    }

    // MARK: - Set Mutations

    /// Extends only this session, copying committed numbers without completion or input state.
    mutating func addSet() -> WorkoutSetID? {
        endNumberEditing()
        guard !hasInvalidNumbers, currentSetsTotal > 0, currentSetsTotal < Int.max,
              let index = items.firstIndex(where: { $0.id == viewedItemID }) else { return nil }
        let item = items[index]
        let previous = row(WorkoutSetID(itemID: item.id, index: item.sets - 1))
        let added = WorkoutSetID(itemID: item.id, index: item.sets)
        items[index].sets += 1
        rows[added] = WorkoutSetDraft(reps: previous.reps, weightKg: previous.weightKg)
        if currentItemID == nil { currentItemID = item.id }
        showsExerciseList = false
        return added
    }

    /// Removes one unfinished set while retaining values and identity of every surviving row.
    mutating func removeSet(_ id: WorkoutSetID, hasStarted: Bool, canEdit: Bool) -> Bool {
        endNumberEditing()
        guard canRemoveSet(id, hasStarted: hasStarted, canEdit: canEdit),
              let index = items.firstIndex(where: { $0.id == id.itemID }) else { return false }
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
        return true
    }

    mutating func toggleSet(_ id: WorkoutSetID) -> ActiveWorkoutToggleOutcome {
        endNumberEditing()
        guard !hasInvalidNumbers, contains(id),
              let item = items.first(where: { $0.id == id.itemID }) else { return .ignored }
        var draft = row(id)
        draft.isDone.toggle()
        rows[id] = draft
        let outcome: ActiveWorkoutToggleOutcome
        if draft.isDone {
            if currentItemID == id.itemID, completedCount(for: item.id) == item.sets { advance(after: item.id) }
            if allSetsCompleted {
                showsExerciseList = true
                outcome = .completedAll
            } else {
                outcome = .completedStartRest(seconds: item.restSeconds)
            }
        } else if restOrigin == id {
            outcome = .uncheckedCancelRest
        } else {
            outcome = .unchecked
        }
        if currentItemID == nil, !allSetsCompleted {
            currentItemID = items.first { completedCount(for: $0.id) < $0.sets }?.id
        }
        return outcome
    }

    // MARK: - Exercise Mutations

    mutating func addExercise(_ exercise: ExerciseSnapshot, hasStarted: Bool) -> WorkoutItemSnapshot? {
        endNumberEditing()
        guard !hasInvalidNumbers else { return nil }
        let item = WorkoutItemSnapshot(
            order: items.count,
            sets: 3,
            targetReps: exercise.measurement.defaultTarget,
            restSeconds: defaultRestSeconds,
            exercise: exercise
        )
        previousOccurrence[item.id] = items.filter { $0.exercise?.name == exercise.name }.count
        items.append(item)
        if hasStarted, currentItemID == nil { currentItemID = item.id }
        return item
    }

    mutating func removeExercise(_ id: UUID, hasStarted: Bool, canEdit: Bool) -> Bool {
        endNumberEditing()
        guard canRemoveExercise(id, canEdit: canEdit), !hasInvalidNumbers,
              let index = items.firstIndex(where: { $0.id == id }) else { return false }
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
        return true
    }

    mutating func moveExercise(_ id: UUID, to targetID: UUID) -> Bool {
        guard !hasInvalidNumbers, let from = items.firstIndex(where: { $0.id == id }),
              let to = items.firstIndex(where: { $0.id == targetID }), from != to else { return false }
        items.insert(items.remove(at: from), at: to)
        for index in items.indices { items[index].order = index }
        return true
    }

    mutating func replaceExercise(_ id: UUID, with exercise: ExerciseSnapshot, canEdit: Bool) -> Bool {
        endNumberEditing()
        guard canReplace(id, canEdit: canEdit), !hasInvalidNumbers,
              let index = items.firstIndex(where: { $0.id == id }) else { return false }
        if items[index].exercise?.measurement != exercise.measurement {
            items[index].targetReps = exercise.measurement.defaultTarget
        }
        items[index].exercise = exercise
        previousOccurrence[id] = 0
        rows = rows.filter { $0.key.itemID != id }
        revealedWeightExercises.remove(id)
        holdTargetOverrides.removeValue(forKey: id)
        return true
    }
}
