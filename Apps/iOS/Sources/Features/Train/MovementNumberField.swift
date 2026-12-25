import Foundation

/// Typed identifier for editable numeric fields in `SessionBuilderViewModel`.
enum MovementNumberField: String, Sendable {
    case sets = "Sets"
    case reps = "Reps"
    case rest = "Rest"

    func key(for id: UUID) -> String { "\(id).\(rawValue)" }
}
