import SwiftUI

struct SessionEditorView: View {
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State var viewModel: SessionEditorViewModel
    var makeMovement: ((ExerciseSnapshot) -> MovementDetailViewModel)?
    let onSaved: (SessionSnapshot) -> Void

    @FocusState private var focusedField: SessionEditorField?
    @State private var showDiscardPrompt = false
    @State private var replacementItem: SessionEditorItemDraft?

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: Theme.space0) {
                NavBarView(title: locale.string(.uiEditLogSession)) {
                    NavigationCloseButton(action: requestClose)
                        .disabled(viewModel.isSaving)
                        .accessibilityIdentifier("sessionEditor.close")
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.space16) {
                        SessionEditorDurationCard(viewModel: viewModel, focusedField: $focusedField)

                        ForEach(viewModel.items) { item in
                            SessionEditorItemCard(
                                viewModel: viewModel,
                                item: item,
                                focusedField: $focusedField,
                                onReplace: viewModel.canReplaceExercises && makeMovement != nil ? {
                                    focusedField = nil
                                    replacementItem = item
                                } : nil
                            )
                        }

                        if !viewModel.hasAtLeastOneSet {
                            Text(.uiSessionKeepAtLeastOneSet)
                                .font(Theme.fontSans(Theme.typeMeta))
                                .foregroundStyle(Theme.danger)
                                .accessibilityIdentifier("sessionEditor.emptyWarning")
                        }
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.top, Theme.space12)
                    .padding(.bottom, Theme.space28)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .safeAreaInset(edge: .bottom, spacing: Theme.space0) {
                    GlassActionButton(
                        title: viewModel.isSaving ? locale.string(.uiDesignSaving) : locale.string(.uiSave),
                        action: saveSession,
                        disabled: !viewModel.canSave
                    )
                    .padding(Theme.cardInset)
                    .background(Theme.bg)
                    .accessibilityIdentifier("sessionEditor.save")
                }
            }
        }
        .foregroundStyle(Theme.text)
        .interactiveDismissDisabled(viewModel.hasChanges || viewModel.isSaving)
        .task { await viewModel.loadExercises() }
        .sheet(item: $replacementItem) { item in
            if let makeMovement {
                ExercisePickerView(
                    viewModel: ExercisePickerViewModel(exercises: viewModel.availableExercises, locale: { [locale] in locale }),
                    makeMovement: makeMovement,
                    title: .uiWorkoutReplace
                ) { exercise in
                    viewModel.replaceExercise(item.id, with: exercise)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.hidden)
            }
        }
        .alert(locale.string(.uiDiscardUnsavedChanges), isPresented: $showDiscardPrompt) {
            Button(locale.string(.uiDiscardChanges), role: .destructive) { dismiss() }
            Button(locale.string(.uiStay), role: .cancel) {}
        }
        .alert(locale.string(.uiError), isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.clearError() } }
        )) {
            Button(locale.string(.uiOkUppercase)) { viewModel.clearError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func requestClose() {
        focusedField = nil
        guard !viewModel.isSaving else { return }
        if viewModel.hasChanges {
            showDiscardPrompt = true
        } else {
            dismiss()
        }
    }

    private func saveSession() {
        focusedField = nil
        Task {
            if let updated = await viewModel.save() {
                onSaved(updated)
                dismiss()
            }
        }
    }
}

#if DEBUG
#Preview("Session Editor") {
    let item = SessionItemSnapshot(
        order: 0,
        exerciseName: "Standard Push-Ups",
        plannedSets: 3,
        plannedReps: 12,
        setReps: [12, 10, 8],
        weightKg: 5,
        setWeightsKg: [0, 2.5, 5]
    )
    let session = SessionSnapshot(durationSeconds: 1450, workoutName: "Upper Body", items: [item])
    SessionEditorView(
        viewModel: SessionEditorViewModel(session: session, sessions: PreviewSessionRepository()),
        onSaved: { _ in }
    )
    .preferredColorScheme(.dark)
}
#endif
