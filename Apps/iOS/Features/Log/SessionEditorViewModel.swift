import Foundation
import Observation

/// Validates and persists edits to a saved workout session without distorting untouched weights.
@MainActor
@Observable
final class SessionEditorViewModel {
    private let session: SessionSnapshot
    private let sessions: any SessionRepository
    private let exercises: (any ExerciseRepository)?
    private let preferences: WorkoutPreferences
    let numberLocale: Locale
    private let parser = WorkoutNumberParser()
    private let originalComparableItems: [SessionItemSnapshot]

    var minutesText: String
    var secondsText: String
    var items: [SessionEditorItemDraft]
    private(set) var availableExercises: [ExerciseSnapshot] = []
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    var canReplaceExercises: Bool { !availableExercises.isEmpty }
    var weightUnitSymbol: String { preferences.weightUnit.rawValue }
    var isMinutesValid: Bool { parsedMinutes != nil }
    var isSecondsValid: Bool { parsedSeconds != nil }
    var hasAtLeastOneSet: Bool { items.contains { !$0.sets.isEmpty } }

    var hasInvalidInput: Bool {
        !isMinutesValid || !isSecondsValid || items.contains { item in
            item.sets.contains { !isRepsValid($0) || !isWeightValid($0, showsWeight: item.showsWeight) }
        }
    }

    var hasChanges: Bool {
        if hasInvalidInput { return true }
        guard let candidate = buildUpdatedSession() else { return true }
        return candidate.durationSeconds != session.durationSeconds || candidate.items != originalComparableItems
    }

    var canSave: Bool {
        !isSaving && hasChanges && !hasInvalidInput && hasAtLeastOneSet
    }

    init(
        session: SessionSnapshot,
        sessions: any SessionRepository,
        exercises: (any ExerciseRepository)? = nil,
        preferences: WorkoutPreferences = WorkoutPreferences(),
        alwaysShowsWeight: Bool = false,
        numberLocale: Locale = .current
    ) {
        self.session = session
        self.sessions = sessions
        self.exercises = exercises
        self.preferences = preferences
        self.numberLocale = numberLocale

        let clampedDuration = max(0, session.durationSeconds)
        self.minutesText = "\(clampedDuration / 60)"
        self.secondsText = "\(clampedDuration % 60)"

        let nonEmptySorted = session.items
            .filter { !$0.setReps.isEmpty }
            .sorted { $0.order < $1.order }

        self.originalComparableItems = nonEmptySorted.enumerated().map { index, item in
            var copy = item
            copy.order = index
            return copy
        }

        let unit = preferences.weightUnit
        self.items = nonEmptySorted.map { item in
            let hasPositivePerSetWeight = item.setWeightsKg?.contains { $0 > 0 } ?? false
            let hasPositiveLegacyWeight = (item.weightKg ?? 0) > 0
            let showsWeight = alwaysShowsWeight || hasPositivePerSetWeight || hasPositiveLegacyWeight
            let sets = item.setReps.indices.map { setIndex in
                let originalWeight = item.weightForSet(at: setIndex)
                let text = originalWeight.map {
                    unit.value(fromKilograms: $0).formatted(
                        .number.precision(.fractionLength(0...2)).grouping(.never).locale(numberLocale)
                    )
                } ?? ""
                return SessionEditorSetDraft(
                    id: UUID(),
                    repsText: "\(item.setReps[setIndex])",
                    weightText: text,
                    originalWeightKg: originalWeight,
                    weightEdited: false
                )
            }
            return SessionEditorItemDraft(
                id: item.id,
                order: item.order,
                exerciseName: item.exerciseName,
                plannedSets: item.plannedSets,
                plannedReps: item.plannedReps,
                legacyWeightKg: item.weightKg,
                hadPerSetWeights: item.setWeightsKg != nil,
                originalSetCount: item.setReps.count,
                showsWeight: showsWeight,
                sets: sets
            )
        }
    }

    func isRepsValid(_ set: SessionEditorSetDraft) -> Bool {
        parser.integer(set.repsText, minimum: 0) != nil
    }

    func isWeightValid(_ set: SessionEditorSetDraft, showsWeight: Bool) -> Bool {
        guard showsWeight else { return true }
        let trimmed = set.weightText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return true }
        return parser.weight(trimmed, locale: numberLocale) != nil
    }

    func updateReps(_ text: String, itemID: UUID, setID: UUID) {
        mutateSet(itemID: itemID, setID: setID) { set in
            set.repsText = text
        }
    }

    func updateWeight(_ text: String, itemID: UUID, setID: UUID) {
        mutateSet(itemID: itemID, setID: setID) { set in
            set.weightText = text
            set.weightEdited = true
        }
    }

    func addSet(to itemID: UUID) {
        guard let itemIndex = items.firstIndex(where: { $0.id == itemID }) else { return }
        let lastSet = items[itemIndex].sets.last
        let fallbackTarget = items[itemIndex].plannedReps > 0
            ? items[itemIndex].plannedReps
            : ExerciseMeasurement.forExercise(items[itemIndex].exerciseName).defaultTarget
        let nextReps = lastSet?.repsText ?? "\(fallbackTarget)"
        let nextWeightText = items[itemIndex].showsWeight ? (lastSet?.weightText ?? "") : ""
        let newSet = SessionEditorSetDraft(
            id: UUID(),
            repsText: nextReps,
            weightText: nextWeightText,
            originalWeightKg: lastSet?.originalWeightKg,
            weightEdited: items[itemIndex].showsWeight
        )
        items[itemIndex].sets.append(newSet)
    }

    func removeSet(_ setID: UUID, from itemID: UUID) {
        guard let itemIndex = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[itemIndex].sets.removeAll { $0.id == setID }
    }

    func revealWeight(for itemID: UUID) {
        guard let itemIndex = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[itemIndex].showsWeight = true
    }

    func loadExercises() async {
        guard let exercises, availableExercises.isEmpty else { return }
        if let loaded = try? await exercises.allExercises() {
            availableExercises = loaded.sorted { $0.name < $1.name }
        }
    }

    func replaceExercise(_ itemID: UUID, with replacement: ExerciseSnapshot) {
        guard let itemIndex = items.firstIndex(where: { $0.id == itemID }) else { return }
        items[itemIndex].exerciseName = replacement.name
    }

    func clearError() {
        errorMessage = nil
    }

    func save() async -> SessionSnapshot? {
        guard canSave, let updated = buildUpdatedSession() else { return nil }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await sessions.save(updated)
            return updated
        } catch {
            errorMessage = preferences.appLanguage.resolvedLocale.string(.uiCouldNotSaveSession)
            return nil
        }
    }

    private var parsedMinutes: Int? {
        guard let value = parser.integer(minutesText, minimum: 0), value <= 1440 else { return nil }
        return value
    }

    private var parsedSeconds: Int? {
        guard let value = parser.integer(secondsText, minimum: 0), value <= 59 else { return nil }
        return value
    }

    private func mutateSet(itemID: UUID, setID: UUID, update: (inout SessionEditorSetDraft) -> Void) {
        guard let itemIndex = items.firstIndex(where: { $0.id == itemID }),
              let setIndex = items[itemIndex].sets.firstIndex(where: { $0.id == setID }) else { return }
        update(&items[itemIndex].sets[setIndex])
    }

    private func buildUpdatedSession() -> SessionSnapshot? {
        guard let minutes = parsedMinutes, let seconds = parsedSeconds else { return nil }

        var builtItems: [SessionItemSnapshot] = []
        for draft in items where !draft.sets.isEmpty {
            var setReps: [Int] = []
            for set in draft.sets {
                guard let reps = parser.integer(set.repsText, minimum: 0) else { return nil }
                setReps.append(reps)
            }

            let preserveLegacy = !draft.hadPerSetWeights
                && draft.sets.allSatisfy { !$0.weightEdited }
                && draft.sets.count == draft.originalSetCount

            let setWeightsKg: [Double]?
            let itemWeightKg: Double?
            if preserveLegacy {
                setWeightsKg = nil
                itemWeightKg = draft.legacyWeightKg
            } else {
                var weights: [Double] = []
                for set in draft.sets {
                    guard isWeightValid(set, showsWeight: draft.showsWeight) else { return nil }
                    if !set.weightEdited {
                        weights.append(set.originalWeightKg ?? 0)
                    } else {
                        let trimmed = set.weightText.trimmingCharacters(in: .whitespaces)
                        if trimmed.isEmpty {
                            weights.append(0)
                        } else if let parsed = parser.weight(trimmed, locale: numberLocale) {
                            weights.append(preferences.weightUnit.kilograms(from: parsed))
                        } else {
                            return nil
                        }
                    }
                }
                setWeightsKg = weights
                itemWeightKg = weights.last ?? 0
            }

            builtItems.append(SessionItemSnapshot(
                id: draft.id,
                order: builtItems.count,
                exerciseName: draft.exerciseName,
                plannedSets: draft.plannedSets,
                plannedReps: draft.plannedReps,
                setReps: setReps,
                weightKg: itemWeightKg,
                setWeightsKg: setWeightsKg
            ))
        }

        return SessionSnapshot(
            id: session.id,
            date: session.date,
            durationSeconds: minutes * 60 + seconds,
            workoutName: session.workoutName,
            items: builtItems
        )
    }
}
