import SwiftUI

struct BuilderMovementCard: View {
    @Environment(\.locale) private var locale
    let viewModel: SessionBuilderViewModel
    let makeMovement: (ExerciseSnapshot) -> MovementDetailViewModel
    let movement: MovementConfig
    let reorderHandle: ExerciseReorderHandle
    @State private var showingEditor = false
    @State private var showingReplacement = false
    @State private var original: MovementConfig?
    @State private var committed = false

    var body: some View {
        WorkoutMovementCard(name: movement.exercise.displayName(locale: locale), sets: movement.sets, reps: movement.reps,
                            restSeconds: movement.restSeconds, isTimed: movement.isTimed, reorderHandle: reorderHandle,
                            editIdentifier: "builder.movement.\(movement.id)", dragIdentifier: "builder.drag.\(movement.id)",
                            replaceIdentifier: "builder.replace.\(movement.id)", onEdit: { original = movement; committed = false; showingEditor = true },
                            onReplace: { showingReplacement = true })
        .disabled(viewModel.hasInvalidNumbers || viewModel.isSaving)
        .sheet(isPresented: $showingEditor, onDismiss: {
            if committed { viewModel.applySmartTimeBudget() } else if let original { viewModel.restoreMovement(original) }
        }, content: {
            BuilderMovementEditor(viewModel: viewModel, movementID: movement.id, makeMovement: makeMovement, onCommit: { committed = true })
                .presentationDetents([.large]).presentationDragIndicator(.hidden)
        })
        .sheet(isPresented: $showingReplacement) {
            ExercisePickerView(viewModel: ExercisePickerViewModel(exercises: viewModel.allExercises, locale: { [locale] in locale }),
                               makeMovement: makeMovement, title: .uiWorkoutReplace) { exercise in
                viewModel.replaceMovement(movement.id, with: exercise)
            }.presentationDetents([.large]).presentationDragIndicator(.hidden)
        }
    }
}
