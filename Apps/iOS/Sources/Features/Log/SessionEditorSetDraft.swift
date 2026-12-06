import Foundation

/// Editable draft for one completed set inside a saved session.
struct SessionEditorSetDraft: Identifiable, Equatable {
    let id: UUID
    var repsText: String
    var weightText: String
    let originalWeightKg: Double?
    var weightEdited: Bool
}
