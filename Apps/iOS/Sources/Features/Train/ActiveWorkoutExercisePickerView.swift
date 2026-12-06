import SwiftUI

struct ActiveWorkoutExercisePickerView: View {
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    let makeMovement: (ExerciseSnapshot) -> MovementDetailViewModel
    let title: LocalizedStringResource
    let onSelect: (ExerciseSnapshot) -> Void
    @State private var isReady = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: Theme.space12) {
            if !isReady || viewModel.isLoadingExercises {
                ProgressView().tint(Theme.accent)
            } else if let error = viewModel.replacementError {
                Text(error).foregroundStyle(Theme.text2)
                GhostButton(title: locale.string(.uiRetry)) { Task { await viewModel.loadReplacementExercises() } }
                GhostButton(title: locale.string(.uiCancel)) { dismiss() }
            } else {
                ExercisePickerView(
                    viewModel: ExercisePickerViewModel(exercises: viewModel.allExercises, locale: { [locale] in locale }),
                    makeMovement: makeMovement,
                    title: title,
                    onAdd: onSelect
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.bg)
        .task { await viewModel.loadReplacementExercises(); isReady = true }
    }
}
