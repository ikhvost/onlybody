import Foundation

/// Editable draft for one exercise item inside a saved session.
struct SessionEditorItemDraft: Identifiable, Equatable {
    let id: UUID
    let order: Int
    var exerciseName: String
    let plannedSets: Int
    let plannedReps: Int
    let legacyWeightKg: Double?
    let hadPerSetWeights: Bool
    let originalSetCount: Int
    var showsWeight: Bool
    var sets: [SessionEditorSetDraft]

    var isTimed: Bool { ExerciseMeasurement.isTimed(exerciseName) }
}
