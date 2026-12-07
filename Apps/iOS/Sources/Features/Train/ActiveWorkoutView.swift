import SwiftUI

struct ActiveWorkoutView: View {
    @Environment(\.locale) private var locale
    @State var viewModel: ActiveWorkoutViewModel
    let makeMovement: (ExerciseSnapshot) -> MovementDetailViewModel
    let onEnd: () -> Void
    let onGuide: (ExerciseSnapshot) -> Void
    let onHistory: (String) -> Void

    @State private var showEndPrompt = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            if viewModel.isLoading {
                ActiveWorkoutLoadingView()
            } else if viewModel.errorMessage != nil && viewModel.items.isEmpty {
                ActiveWorkoutErrorView(
                    errorMessage: viewModel.errorMessage,
                    onEnd: onEnd
                )
            } else if viewModel.isComplete {
                ActiveWorkoutCompletionView(
                    elapsedString: formatTime(viewModel.elapsedSeconds),
                    completedSets: viewModel.completedSetCount,
                    saveState: viewModel.saveState,
                    onRetry: { Task { await viewModel.retrySave() } },
                    errorMessage: viewModel.errorMessage,
                    onEnd: onEnd,
                    summary: viewModel.completionSummary,
                    weightUnit: viewModel.weightUnit,
                    productBrand: viewModel.productBrand,
                    productDisplayName: viewModel.productDisplayName,
                    onHistory: onHistory
                )
            } else if !viewModel.items.isEmpty {
                if viewModel.showsExerciseList {
                    ActiveWorkoutSessionList(viewModel: viewModel, makeMovement: makeMovement, onClose: onEnd, onEnd: { showEndPrompt = true })
                } else {
                    ActiveWorkoutContentView(
                        viewModel: viewModel,
                        onGuide: { if let exercise = viewModel.currentItem?.exercise { onGuide(exercise) } },
                        onHistory: { onHistory(viewModel.currentExerciseName) }
                    )
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: Theme.space0) {
            if let error = viewModel.recoveryErrorMessage ?? viewModel.historyErrorMessage, !viewModel.items.isEmpty, !viewModel.isComplete {
                HStack(spacing: Theme.space12) {
                    Text(error).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                    Button(locale.string(.uiRetry)) { Task { viewModel.checkpoint(); await viewModel.loadPreviousPerformances() } }
                        .font(Theme.fontSans(Theme.typeMeta, .bold)).frame(minHeight: Theme.touchSize)
                }.padding(.horizontal, Theme.horizontalPadding).background(Theme.surface)
            }
        }
        .alert(locale.string(.uiEndWorkout), isPresented: $showEndPrompt) {
            Button(locale.string(.uiEndSave)) {
                Task {
                    await viewModel.endSession()
                    // Keep the result screen visible for success, failure, and empty completion.
                }
            }
            Button(locale.string(.uiEndWithoutSaving), role: .destructive) {
                Task { if await viewModel.discardSession() { onEnd() } }
            }
            Button(locale.string(.uiContinue), role: .cancel) {}
        } message: {
            Text(.uiSaveYourCompletedSetsOrEndWithoutAddingThisWorkout)
        }
        .task {
            await viewModel.load()
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.completedSetCount)
        .sensoryFeedback(.selection, trigger: viewModel.viewedItemID)
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.holdStartCueCount)
        .sensoryFeedback(.success, trigger: viewModel.holdTargetCueCount)
    }

    private func formatTime(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond(padMinuteToLength: 2)))
    }
}

#if DEBUG
#Preview("Active Workout") {
    let exercise = ExerciseSnapshot(name: "Push-Ups", primaryMuscle: "Chest")
    let workout = WorkoutSnapshot(
        name: "Full Body",
        items: [WorkoutItemSnapshot(exercise: exercise)]
    )
    return ActiveWorkoutView(
        viewModel: ActiveWorkoutViewModel(
            workouts: PreviewWorkoutRepository(workouts: [workout]),
            sessions: PreviewSessionRepository(),
            workoutId: workout.id
        ),
        makeMovement: { MovementDetailViewModel(exercise: $0, allowsVideoLoading: false) },
        onEnd: {},
        onGuide: { _ in },
        onHistory: { _ in }
    )
    .preferredColorScheme(.dark)
}
#endif
