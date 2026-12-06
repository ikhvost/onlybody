import SwiftUI

struct ExerciseHistoryView: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @AccessibilityFocusState private var isTitleFocused: Bool
    @State var viewModel: ExerciseHistoryViewModel
    var backLabel: LocalizedStringResource = .uiBackToWorkout

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: Theme.space0) {
                NavBarView {
                    Button {
                        dismiss()
                    } label: {
                        ChevronIcon(isBack: true, color: Theme.text, size: Theme.type20)
                            .frame(width: Theme.touchSize, height: Theme.touchSize)
                            .contentShape(.rect)
                        .frame(minHeight: Theme.space44)
                    }
                    .buttonStyle(.glass).buttonBorderShape(.circle)
                    .accessibilityLabel(Text(backLabel))
                    .accessibilityIdentifier("exerciseHistory.back")
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.space20) {
                        Text(CatalogLocalization.exercise(viewModel.exerciseName, locale: locale))
                            .font(Theme.fontSans(Theme.type28, .heavy))
                            .foregroundStyle(Theme.text)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityFocused($isTitleFocused)
                            .accessibilityIdentifier("exerciseHistory.name")

                        if viewModel.isLoading {
                            ProgressView(locale.string(.uiLoadingHistory))
                                .tint(Theme.accent)
                                .foregroundStyle(Theme.text2)
                        } else if let error = viewModel.errorMessage {
                            Text(error)
                                .font(Theme.fontSans(Theme.typeMeta))
                                .foregroundStyle(Theme.text2)
                            GhostButton(title: locale.string(.uiRetry)) { Task { await viewModel.load() } }
                                .accessibilityIdentifier("exerciseHistory.retry")
                        } else if viewModel.entries.isEmpty {
                            Text(.uiNoCompletedSetsYet)
                                .font(Theme.fontSans(Theme.type18, .semibold))
                                .foregroundStyle(Theme.text)
                                .accessibilityIdentifier("exerciseHistory.empty")
                            Text(.uiAfterYouSaveAWorkoutWithThisExerciseItsDate)
                                .font(Theme.fontSans(Theme.typeMeta))
                                .foregroundStyle(Theme.text2)
                        } else {
                            ExerciseProgressRecordsView(
                                summary: viewModel.progress,
                                formattedWeight: { viewModel.formattedWeight($0, locale: locale) }
                            )

                            if viewModel.progress.hasTrendChart {
                                ExerciseProgressChartView(
                                    summary: viewModel.progress,
                                    selectedMetric: $viewModel.selectedMetric,
                                    chartValue: viewModel.chartValue(for:)
                                )
                            }

                            MonoLabel(text: locale.string(.uiSessions), size: Theme.typeMeta, color: Theme.text2)
                            LazyVStack(spacing: Theme.space14) {
                                ForEach(viewModel.entries) { entry in
                                    ExerciseHistoryRow(entry: entry, weightText: viewModel.weightText)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.vertical, Theme.space20)
                }
                .scrollIndicators(.hidden)
            }
        }
        .background(BackSwipeBridge().allowsHitTesting(false))
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if voiceOverEnabled {
                Task {
                    try? await Task.sleep(for: .milliseconds(350))
                    isTitleFocused = true
                }
            }
            await viewModel.load()
        }
    }
}

#if DEBUG
#Preview("Exercise history — progress") {
    let item1 = SessionItemSnapshot(exerciseName: "Standard Push-Ups", setReps: [12, 10, 8], setWeightsKg: [0, 2.5, 5])
    let item2 = SessionItemSnapshot(exerciseName: "Standard Push-Ups", setReps: [12, 12, 10], setWeightsKg: [5, 7.5, 10])
    let item3 = SessionItemSnapshot(exerciseName: "Standard Push-Ups", setReps: [12, 10, 10], setWeightsKg: [10, 12.5, 15])
    let sessions = [
        SessionSnapshot(date: Date(timeIntervalSince1970: 1_788_000_000), workoutName: "Upper Body", items: [item1]),
        SessionSnapshot(date: Date(timeIntervalSince1970: 1_789_000_000), workoutName: "Upper Body", items: [item2]),
        SessionSnapshot(date: Date(timeIntervalSince1970: 1_790_000_000), workoutName: "Upper Body", items: [item3]),
    ]
    ExerciseHistoryView(viewModel: ExerciseHistoryViewModel(
        exerciseName: item1.exerciseName, sessions: PreviewSessionRepository(sessions: sessions)
    ))
    .preferredColorScheme(.dark)
}

#Preview("Empty exercise history") {
    ExerciseHistoryView(viewModel: ExerciseHistoryViewModel(
        exerciseName: "Standard Push-Ups", sessions: PreviewSessionRepository()
    ))
    .preferredColorScheme(.dark)
}
#endif
