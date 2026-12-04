import SwiftUI

struct ActiveWorkoutCompletionView: View {
    @Environment(\.locale) private var locale
    let elapsedString: String
    let completedSets: Int
    let saveState: SessionSaveState
    let onRetry: () -> Void
    let errorMessage: String?
    let onEnd: () -> Void
    var summary: WorkoutCompletionSummary?
    var weightUnit: WeightUnit = .kilograms
    var productBrand: ProductBrand = .onlyBody
    var productDisplayName: String = "OnlyBody"
    var onHistory: ((String) -> Void)?

    @State private var selectedTab: CompletionVisualTab = .muscles
    @State private var selectedMuscle: MuscleGroup?
    @State private var selectedDate: Date?
    @State private var expandedExerciseIDs: Set<UUID> = []
    @State private var showShareSheet = false

    var body: some View {
        ScrollView {
            if completedSets > 0, let summary {
                VStack(spacing: Theme.sectionGap) {
                    CompletionHeroSection(
                        workoutName: summary.workoutName,
                        elapsedString: elapsedString,
                        durationDeltaSeconds: summary.durationDeltaSeconds,
                        saveState: saveState,
                        statusText: status
                    )
                    CompletionMetricsGrid(summary: summary, weightUnit: weightUnit)
                    CompletionVisualCard(
                        summary: summary,
                        saveState: saveState,
                        weightUnit: weightUnit,
                        selectedTab: $selectedTab,
                        selectedMuscle: $selectedMuscle,
                        selectedDate: $selectedDate
                    )
                    CompletionRecordsSection(records: summary.records, weightUnit: weightUnit) { exerciseName in
                        if let match = summary.exercises.first(where: { $0.exerciseName == exerciseName }) {
                            expandedExerciseIDs.insert(match.id)
                        }
                    }
                    CompletionExercisesSection(
                        exercises: summary.exercises,
                        weightUnit: weightUnit,
                        expandedIDs: $expandedExerciseIDs,
                        onHistory: onHistory
                    )
                }
                .padding(.horizontal, Theme.horizontalPadding)
                .padding(.vertical, Theme.space24)
            } else {
                VStack(spacing: Theme.sectionGap) {
                    Text(.uiSessionComplete).font(Theme.fontSans(Theme.typeHeading, .bold))
                    Text(elapsedString).font(Theme.fontMono(Theme.typeTimer)).foregroundStyle(Theme.accent)
                    Text(.uiDesignCompletedSets).font(Theme.fontSans(Theme.typeBody))
                    Text(completedSets, format: .number).font(Theme.fontMono(Theme.typeNumber))
                        .accessibilityIdentifier("completion.sets")
                    Text(status).font(Theme.fontSans(Theme.typeBody))
                        .foregroundStyle(saveState == .failed ? Theme.danger : Theme.text2)
                        .accessibilityIdentifier("completion.status")
                }
                .padding(Theme.horizontalPadding)
            }
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Theme.space12) {
                if saveState == .failed {
                    PrimaryButton(title: locale.string(.uiRetrySave), action: onRetry)
                        .accessibilityIdentifier("completion.retry")
                } else {
                    HStack(spacing: Theme.space12) {
                        if completedSets > 0, summary != nil {
                            Button {
                                showShareSheet = true
                            } label: {
                                HStack(spacing: Theme.space8) {
                                    ShareIcon(color: Theme.text, size: Theme.type18)
                                        .accessibilityHidden(true)
                                    Text(.uiCompletionShare)
                                        .font(Theme.fontSans(Theme.typeBody, .medium))
                                        .foregroundStyle(Theme.text)
                                }
                                .padding(.horizontal, Theme.space16)
                                .frame(minHeight: Theme.buttonHeight)
                                .background(Theme.surface2, in: .capsule)
                            }
                            .buttonStyle(PressableButtonStyle())
                            .accessibilityIdentifier("completion.share")
                        }

                        PrimaryButton(
                            title: locale.string(.uiClose),
                            action: onEnd,
                            disabled: saveState != .saved && saveState != .noCompletedSets
                        )
                        .accessibilityIdentifier("active.close")
                    }
                }
            }
            .padding(Theme.cardInset)
            .background(Theme.bg)
        }
        .sheet(isPresented: $showShareSheet) {
            if let summary {
                CompletionShareSheet(
                    summary: summary,
                    elapsedString: elapsedString,
                    weightUnit: weightUnit,
                    productBrand: productBrand,
                    productDisplayName: productDisplayName
                )
            }
        }
        .sensoryFeedback(.success, trigger: saveState == .saved)
        .foregroundStyle(Theme.text)
        .background(Theme.bg)
    }

    private var status: String {
        switch saveState {
        case .saved: locale.string(.uiDesignSaved)
        case .failed: errorMessage ?? locale.string(.uiCouldNotSaveSession)
        case .noCompletedSets: locale.string(.uiDesignNoSets)
        case .idle, .saving: locale.string(.uiDesignSaving)
        }
    }
}
