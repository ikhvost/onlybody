import SwiftUI

struct BuilderMovements: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SessionBuilderViewModel
    let makeMovement: (ExerciseSnapshot) -> MovementDetailViewModel
    @Binding var isShowingExercisePicker: Bool
    @Binding var dragLocation: CGPoint?

    var body: some View {
        if viewModel.mode == .manual || viewModel.isDailySmart || !viewModel.movements.isEmpty {
            VStack(alignment: .leading, spacing: Theme.space10) {
                HStack {
                    MonoLabel(text: locale.string(.uiMovements), size: Theme.typeMeta, color: Theme.text2, tracking: 0.5)
                    Spacer()
                    if viewModel.mode == .manual || viewModel.isDailySmart {
                    Button {
                        isShowingExercisePicker = true
                    } label: {
                        HStack(spacing: Theme.space5) {
                            PlusIcon(color: Theme.text, size: Theme.typeMeta)
                            Text(.uiAdd)
                                .font(Theme.fontSans(Theme.typeMeta, .bold))
                                .foregroundStyle(Theme.text)
                        }
                        .padding(.horizontal, Theme.space12)
                        .padding(.vertical, Theme.space5)
                        .frame(minHeight: Theme.touchSize)
                        .contentShape(.rect)
                        .background(Theme.surface2)
                        .clipShape(.capsule)
                    }
                    .buttonStyle(PressableButtonStyle(animates: false))
                    .accessibilityIdentifier("builder.add")
                    .frame(minHeight: Theme.touchSize)
                    }
                }
                .padding(.horizontal, Theme.horizontalPadding)

                if viewModel.isDailySmart { BuilderRerollButton(viewModel: viewModel) }

                if viewModel.movements.isEmpty {
                    MonoLabel(
                        text: locale.string(.uiNoMovementsYet),
                        size: Theme.typeMeta,
                        color: Theme.text3,
                        tracking: 0.5
                    )
                    .frame(maxWidth: .infinity)
                    .padding(Theme.space22)
                    .background(Theme.surface)
                    .clipShape(.rect(cornerRadius: Theme.cornerRadius))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.cornerRadius)
                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(Theme.border2)
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                } else {
                    ExerciseReorderStack(items: viewModel.movements, spacing: Theme.space6,
                                         isEnabled: !viewModel.hasInvalidNumbers && !viewModel.isSaving,
                                         dragLocation: $dragLocation, onMove: viewModel.moveMovement) { movement, handle in
                        BuilderMovementCard(viewModel: viewModel, makeMovement: makeMovement, movement: movement, reorderHandle: handle)
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                }
            }
            .padding(.top, Theme.space16)
        }
    }
}
