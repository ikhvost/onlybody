import Foundation
import SwiftUI

struct SessionDetailView: View {
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @State var viewModel: SessionDetailViewModel
    var makeEditor: ((SessionSnapshot) -> SessionEditorViewModel)?
    var makeMovement: ((ExerciseSnapshot) -> MovementDetailViewModel)?
    var onExerciseHistory: ((String) -> Void)?
    var onSessionUpdated: ((SessionSnapshot) -> Void)?
    var onSessionDeleted: (() -> Void)?

    @State private var isShowingEditor = false
    @State private var showDeletePrompt = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: Theme.space0) {
                NavBarView(title: viewModel.session.workoutName) {
                    Button {
                        dismiss()
                    } label: {
                        ChevronIcon(isBack: true, color: Theme.text, size: Theme.type20)
                            .frame(width: Theme.touchSize, height: Theme.touchSize)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.glass).buttonBorderShape(.circle)
                    .accessibilityLabel(Text(.uiBackToLog))
                } trailing: {
                    if makeEditor != nil {
                        Button {
                            isShowingEditor = true
                        } label: {
                            EditIcon(color: Theme.text, size: Theme.type20)
                                .frame(width: Theme.touchSize, height: Theme.touchSize)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.glass).buttonBorderShape(.circle)
                        .disabled(viewModel.isDeleting)
                        .accessibilityLabel(Text(.uiDesignEdit))
                        .accessibilityIdentifier("session.edit")
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.space0) {
                        MonoLabel(text: viewModel.formattedDate, size: Theme.typeMeta, color: Theme.text3, tracking: 1.0)
                            .padding(.bottom, Theme.space6)

                        HStack(spacing: Theme.space10) {
                            HStack(spacing: Theme.space3) {
                                Text(Duration.seconds(viewModel.session.durationSeconds).formatted(.time(pattern: .minuteSecond)))
                                    .font(Theme.fontMono(Theme.type24, .medium))
                                    .foregroundStyle(Theme.accent)
                                    .accessibilityIdentifier("session.duration")
                                Text(.uiMin)
                                    .font(Theme.fontMono(Theme.typeMeta))
                                    .foregroundStyle(Theme.text2)
                            }
                        }
                        .padding(.bottom, Theme.space24)

                        Rectangle()
                            .fill(Theme.border)
                            .frame(height: 1)
                            .padding(.bottom, Theme.space16)

                        ForEach(viewModel.items.enumerated(), id: \.element.id) { index, item in
                            SessionItemRow(
                                item: item,
                                isLast: index == viewModel.items.count - 1,
                                weightText: viewModel.weightText,
                                onSelectExercise: onExerciseHistory
                            )
                        }

                        if viewModel.canDelete {
                            Button(locale.string(.uiDeleteSession), role: .destructive) {
                                showDeletePrompt = true
                            }
                            .font(Theme.fontSans(Theme.type15, .semibold))
                            .foregroundStyle(Theme.danger)
                            .frame(minHeight: Theme.touchSize)
                            .padding(.top, Theme.space20)
                            .disabled(viewModel.isDeleting)
                            .accessibilityIdentifier("session.delete")
                        }
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.top, Theme.space16)
                    .padding(.bottom, Theme.space24)
                }
                .scrollIndicators(.hidden)
            }
        }
        .background(BackSwipeBridge().allowsHitTesting(false))
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isShowingEditor) {
            if let makeEditor {
                SessionEditorView(viewModel: makeEditor(viewModel.session), makeMovement: makeMovement) { updated in
                    viewModel.apply(updated)
                    onSessionUpdated?(updated)
                }
            }
        }
        .alert(locale.string(.uiDeleteSessionTitle), isPresented: $showDeletePrompt) {
            Button(locale.string(.uiDeleteSession), role: .destructive) {
                Task {
                    if await viewModel.delete() {
                        if let onSessionDeleted { onSessionDeleted() } else { dismiss() }
                    }
                }
            }
            Button(locale.string(.uiCancel), role: .cancel) {}
        } message: {
            Text(.uiDeleteSessionMessage)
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
}

#if DEBUG
#Preview("Session Detail") {
    var session = SessionSnapshot()
    session.workoutName = "Full Body"
    session.durationSeconds = 1450

    session.date = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 1)) ?? .now

    var item1 = SessionItemSnapshot()
    item1.order = 0
    item1.exerciseName = "Push-Ups"
    item1.plannedSets = 3
    item1.plannedReps = 12
    item1.setReps = [12, 12, 12]

    var item2 = SessionItemSnapshot()
    item2.order = 1
    item2.exerciseName = "Pull-Ups"
    item2.plannedSets = 3
    item2.plannedReps = 8
    item2.setReps = [8, 8, 8]

    session.items = [item1, item2]

    return SessionDetailView(viewModel: SessionDetailViewModel(session: session))
        .preferredColorScheme(.dark)
}
#endif
