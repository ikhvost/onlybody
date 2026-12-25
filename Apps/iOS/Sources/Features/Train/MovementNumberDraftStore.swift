import Foundation

/// Tracks raw numeric text drafts, validation errors, and focus-entry values for session builder rows.
struct MovementNumberDraftStore: Sendable {
    var inputs: [String: String] = [:]
    var errors: Set<String> = []
    private(set) var originalEditingReps: [UUID: Int] = [:]

    var hasErrors: Bool { !errors.isEmpty }

    func text(_ field: String, movement: MovementConfig) -> String {
        let value = field == MovementNumberField.sets.rawValue ? movement.sets
            : field == MovementNumberField.reps.rawValue ? movement.reps : movement.restSeconds
        return inputs["\(movement.id).\(field)"] ?? String(value)
    }

    func hasError(_ field: String, id: UUID) -> Bool {
        errors.contains("\(id).\(field)")
    }

    mutating func reset() {
        inputs = [:]
        errors = []
        originalEditingReps = [:]
    }

    mutating func removeAll(for id: UUID) {
        originalEditingReps.removeValue(forKey: id)
        let prefix = id.uuidString
        inputs = inputs.filter { !$0.key.hasPrefix(prefix) }
        errors = errors.filter { !$0.hasPrefix(prefix) }
    }

    mutating func clearField(_ field: MovementNumberField, for id: UUID) {
        let key = field.key(for: id)
        inputs.removeValue(forKey: key)
        errors.remove(key)
    }

    mutating func clearSuffix(_ suffix: String) {
        inputs = inputs.filter { !$0.key.hasSuffix(suffix) }
        errors = errors.filter { !$0.hasSuffix(suffix) }
    }

    mutating func retain(ids: Set<UUID>) {
        let remaining = Set(ids.map(\.uuidString))
        originalEditingReps = originalEditingReps.filter { remaining.contains($0.key.uuidString) }
        inputs = inputs.filter { remaining.contains(String($0.key.prefix(36))) }
        errors = errors.filter { remaining.contains(String($0.prefix(36))) }
    }

    mutating func beginRepsEditing(id: UUID, currentReps: Int) {
        guard originalEditingReps[id] == nil else { return }
        originalEditingReps[id] = currentReps
        if !hasError(MovementNumberField.reps.rawValue, id: id) {
            inputs[MovementNumberField.reps.key(for: id)] = ""
        }
    }

    mutating func endRepsEditing(id: UUID) -> Int? {
        guard let original = originalEditingReps.removeValue(forKey: id) else { return nil }
        let key = MovementNumberField.reps.key(for: id)
        guard inputs[key] == "" else { return nil }
        inputs.removeValue(forKey: key)
        errors.remove(key)
        return original
    }

    mutating func takeAllEditingRepsIDs() -> [UUID] {
        Array(originalEditingReps.keys)
    }

    mutating func enter(_ text: String, field: String, id: UUID, minimumRest: Int) -> Int? {
        let key = "\(id).\(field)"
        inputs[key] = text
        if field == MovementNumberField.reps.rawValue, text.isEmpty, let original = originalEditingReps[id] {
            errors.remove(key)
            return original
        }
        let minimum = field == MovementNumberField.rest.rawValue ? minimumRest : 1
        guard let value = WorkoutNumberParser().integer(text, minimum: minimum) else {
            errors.insert(key)
            return nil
        }
        errors.remove(key)
        return value
    }
}
