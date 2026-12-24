import SwiftUI

struct MovementDetailView: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @AccessibilityFocusState private var isTitleFocused: Bool
    @State var viewModel: MovementDetailViewModel
    var backLabel: LocalizedStringResource = .uiBackToLibrary
    var usesCloseButton = false
    var onHistory: (() -> Void)?
    var onAddToWorkout: (() -> Void)?
    var canAddToWorkout = true

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: Theme.space0) {
                NavBarView {
                    Button {
                        dismiss()
                    } label: {
                        Group {
                            if usesCloseButton {
                                CloseIcon(color: Theme.text, size: Theme.type20)
                            } else {
                                ChevronIcon(isBack: true, color: Theme.text, size: Theme.type20)
                            }
                        }
                        .frame(width: Theme.touchSize, height: Theme.touchSize)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.glass).buttonBorderShape(.circle)
                    .accessibilityLabel(Text(backLabel))
                    .accessibilityIdentifier(usesCloseButton ? "movement.close" : "movement.back")
                } trailing: {
                    HStack(spacing: Theme.space8) {
                        if let shareURL = viewModel.shareURL {
                            ShareLink(
                                item: shareURL,
                                preview: SharePreview(viewModel.exercise.displayName(locale: locale))
                            ) {
                                ShareIcon(color: Theme.text, size: Theme.type24)
                                    .frame(width: Theme.touchSize, height: Theme.touchSize)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.glass).buttonBorderShape(.circle)
                            .accessibilityLabel(Text(.uiShareExercise))
                            .accessibilityIdentifier("movement.share")
                        }

                        if let onHistory {
                            Button(action: onHistory) {
                                HStack(spacing: Theme.space6) {
                                    LogIcon(color: Theme.accent, size: Theme.type16)
                                    Text(.uiHistory)
                                        .font(Theme.fontSans(Theme.typeMeta, .semibold))
                                        .foregroundStyle(Theme.text)
                                }
                                .padding(.horizontal, Theme.space12)
                                .frame(minHeight: Theme.touchSize)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.glass).buttonBorderShape(.capsule)
                            .accessibilityLabel(Text(.uiShowExerciseHistory))
                            .accessibilityIdentifier("movement.history")
                        }
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.space16) {
                        VStack(alignment: .leading, spacing: Theme.space4) {
                            Text(viewModel.exercise.displayName(locale: locale))
                                .font(Theme.fontSans(Theme.typeHeading, .bold))
                                .tracking(-0.8)
                                .foregroundStyle(Theme.text)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityFocused($isTitleFocused)

                        }

                        MovementDemonstrationView(viewModel: viewModel)

                        MovementTechniqueTipsView(tips: viewModel.techniqueTips)

                        Rectangle()
                            .fill(Theme.border)
                            .frame(height: 1)

                        HStack(spacing: Theme.space8) {
                            Text(.uiEquipment)
                                .font(Theme.fontSans(Theme.typeMeta))
                                .foregroundStyle(Theme.text2)

                            Spacer()

                            Text(viewModel.exercise.equipmentLabel(locale: locale))
                                .font(Theme.fontMono(Theme.typeMeta, .bold))
                                .foregroundStyle(Theme.text)
                        }

                        VStack(alignment: .leading, spacing: Theme.space8) {
                            MonoLabel(text: locale.string(.uiPrimaryMuscles), size: Theme.typeMeta, tracking: 0.8)

                            HStack(spacing: Theme.space8) {
                                Rectangle()
                                    .fill(Theme.accent)
                                    .frame(width: 8, height: 8)
                                    .clipShape(.rect(cornerRadius: 1))

                                Text(viewModel.exercise.primaryMuscleLabel(locale: locale))
                                    .font(Theme.fontSans(Theme.type15, .semibold))
                                    .foregroundStyle(Theme.text)
                            }
                        }

                        VStack(alignment: .leading, spacing: Theme.space8) {
                            MonoLabel(text: locale.string(.uiSecondary), size: Theme.typeMeta, tracking: 0.8)

                            HStack(alignment: .top, spacing: Theme.space8) {
                                Rectangle()
                                    .fill(Theme.muscleDiagramSecondary)
                                    .frame(width: 8, height: 8)
                                    .clipShape(.rect(cornerRadius: 1))
                                    .padding(.top, Theme.space4)

                                Text(viewModel.exercise.supportingMuscleLabel(locale: locale))
                                    .font(Theme.fontSans(Theme.typeMeta))
                                    .foregroundStyle(Theme.text2)
                            }

                            MovementMuscleDiagramView(viewModel: viewModel)
                        }

                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.top, Theme.space16)
                    .padding(.bottom, Theme.space24)
                }
                .scrollIndicators(.hidden)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: Theme.space0) {
            if let onAddToWorkout {
                PrimaryButton(
                    title: locale.string(.uiAddToWorkout),
                    action: onAddToWorkout,
                    disabled: !canAddToWorkout
                )
                .padding(Theme.cardInset)
                .background(Theme.bg)
                .accessibilityIdentifier("movement.addToWorkout")
            }
        }
        .background(BackSwipeBridge(shouldBegin: { !usesCloseButton }).allowsHitTesting(false))
        .toolbar(.hidden, for: .navigationBar)
        .task {
            guard voiceOverEnabled else { return }
            try? await Task.sleep(for: .milliseconds(350))
            isTitleFocused = true
        }
    }
}

#if DEBUG
#Preview("Movement Detail") {
    var exercise = ExerciseSnapshot()
    exercise.name = "Bulgarian Split Squats"
    exercise.primaryMuscle = "Quads"
    exercise.secondaryMuscles = ["Glutes"]
    exercise.equipment = ["None"]
    return MovementDetailView(
        viewModel: MovementDetailViewModel(
            exercise: exercise,
            demonstration: ExerciseDemonstrationCatalog.demonstration(for: exercise.name),
            techniqueTips: ExerciseTechniqueCatalog.tips(for: exercise.name),
            shareURL: ExerciseShareLink.url(for: exercise.name, brand: .onlyBody),
            allowsVideoLoading: false
        )
    )
    .preferredColorScheme(.dark)
}
#endif
