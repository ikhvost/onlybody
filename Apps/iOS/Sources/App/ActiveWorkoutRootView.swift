import SwiftUI
import WidgetKit

struct ActiveWorkoutRootView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let composition: AppComposition
    let viewModel: ActiveWorkoutViewModel
    let deepLinkRouter: ExerciseDeepLinkRouter
    let onEnd: () -> Void
    @State private var path: [ActiveWorkoutRoute] = []

    private var shouldKeepScreenAwake: Bool {
        scenePhase == .active && viewModel.keepsScreenAwake
    }

    var body: some View {
        NavigationStack(path: $path) {
            ActiveWorkoutView(
                viewModel: viewModel,
                makeMovement: composition.movement,
                onEnd: onEnd,
                onGuide: { path.append(.guide(exerciseID: $0.id)) },
                onHistory: { path.append(.history(exerciseName: $0)) }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ActiveWorkoutRoute.self) { route in
                switch route {
                case .guide(let exerciseID):
                    if let exercise = viewModel.items.compactMap(\.exercise).first(where: { $0.id == exerciseID }) {
                        MovementDetailView(viewModel: composition.movement(exercise), backLabel: .uiBackToWorkout)
                    }
                case .history(let exerciseName):
                    ExerciseHistoryView(viewModel: composition.exerciseHistory(exerciseName: exerciseName))
                }
            }
        }
        .font(Theme.fontSans(Theme.typeBody))
        .transaction { transaction in
            if reduceMotion { transaction.animation = nil; transaction.disablesAnimations = true }
        }
        .preferredColorScheme(.dark)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.synchronizeRest() } else { viewModel.suspend() }
        }
        .onChange(of: shouldKeepScreenAwake, initial: true) { _, isDisabled in
            composition.setIdleTimerDisabled(isDisabled)
        }
        .onDisappear {
            composition.setIdleTimerDisabled(false)
        }
        .onContinueUserActivity(NSUserActivityTypeLiveActivity) { _ in
            path.removeAll()
            viewModel.resume()
        }
        .sheet(item: Binding(
            get: { deepLinkRouter.activeWorkoutExercise },
            set: { if $0 == nil { deepLinkRouter.dismissActiveWorkoutExercise() } }
        )) { exercise in
            MovementDetailView(
                viewModel: composition.movement(exercise),
                backLabel: .uiClose,
                usesCloseButton: true,
                onAddToWorkout: viewModel.isComplete ? nil : {
                    if let added = viewModel.addExercise(exercise) {
                        if !viewModel.showsExerciseList {
                            path.removeAll()
                            viewModel.showExercise(added.id)
                        }
                        deepLinkRouter.dismissActiveWorkoutExercise()
                    }
                },
                canAddToWorkout: viewModel.canAddExercise
            )
            .preferredColorScheme(.dark)
        }
    }
}
