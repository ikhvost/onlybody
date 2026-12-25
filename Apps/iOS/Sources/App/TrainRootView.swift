import SwiftUI

struct TrainRootView: View {
    @Environment(\.locale) private var locale
    let composition: AppComposition
    @Environment(\.scenePhase) private var scenePhase
    @Binding var path: [TrainRoute]
    let deepLinkRouter: ExerciseDeepLinkRouter
    let onSessionSaved: () -> Void
    let onDataImported: () -> Void
    @State private var viewModel: TrainViewModel
    @State private var selectedExercise: ExerciseSnapshot?
    @State private var didRestore = false
    @State private var recoveryError = false
    @State private var activeWorkout: ActiveWorkoutViewModel?
    @State private var isSceneActive = true

    init(
        composition: AppComposition,
        path: Binding<[TrainRoute]>,
        deepLinkRouter: ExerciseDeepLinkRouter,
        onSessionSaved: @escaping () -> Void,
        onDataImported: @escaping () -> Void = {}
    ) {
        self.composition = composition
        _path = path
        self.deepLinkRouter = deepLinkRouter
        self.onSessionSaved = onSessionSaved
        self.onDataImported = onDataImported
        _viewModel = State(initialValue: composition.train())
    }

    var body: some View {
        NavigationStack(path: $path) {
            TrainView(
                viewModel: viewModel,
                showSettings: { path.append(.settings) },
                showMusclePicker: { path.append(.creation) },
                showSessionBuilder: { editWorkout($0) },
                onStartWorkout: { startWorkout($0) },
                onOverview: { openWorkoutOverview($0) }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: TrainRoute.self) { route in
                switch route {
                case .smart(let id, let targets, let opensPreview):
                    SmartSelectionView(viewModel: composition.smart(workoutID: id, targets: targets, opensPreview: opensPreview),
                        makeBuilder: composition.dailyBuilder, makeMovement: composition.movement, onSaved: { path = [] }, onStart: { workout in
                            path = []
                            activeWorkout = composition.active(workoutID: workout.id, reviewedWorkout: workout)
                        })
                case .creation:
                    WorkoutCreationView(onManual: { path.append(.sessionBuilder(workoutID: nil)) },
                                        onSmart: { path.append(.smart(workoutID: nil)) })
                case .overview(let id):
                    WorkoutOverviewView(viewModel: composition.overview(workoutID: id),
                                        onEdit: { editWorkout(id) },
                                        onStart: { startWorkout(id) },
                                        onExercise: { selectedExercise = $0; path.append(.guide(exerciseID: $0.id)) })
                case .guide(let id):
                    if let selectedExercise, selectedExercise.id == id {
                        MovementDetailView(viewModel: composition.movement(selectedExercise), backLabel: .uiDesignOverview)
                            .id(selectedExercise.id)
                    } else {
                        Text(.uiMovementUnavailable).foregroundStyle(Theme.text2)
                    }
                case .settings:
                    SettingsView(
                        viewModel: composition.settings(onDataImported: { onDataImported() }),
                        onNotifications: { path.append(.notifications) }
                    )
                case .notifications:
                    NotificationsView(viewModel: composition.notifications())
                case .sessionBuilder(let id, let targets):
                    SessionBuilderView(
                        viewModel: composition.builder(workout: nil, targets: targets, workoutID: id),
                        makeMovement: composition.movement,
                        onSaved: {
                            if path.contains(where: { if case .overview = $0 { return true }; return false }) {
                                path.removeLast()
                            } else { path = [] }
                        },
                        onDeleted: { path = [] }
                    )
                }
            }
        }
        .task { await restoreWorkout() }
        .task(id: "\(didRestore)-\(activeWorkout != nil)") {
            await deepLinkRouter.setActiveWorkoutState(restored: didRestore, isPresented: activeWorkout != nil)
        }
        .disabled(!didRestore)
        .alert(locale.string(.uiCouldNotLoadWorkout), isPresented: $recoveryError) {
            Button(locale.string(.uiRetry)) { Task { await restoreWorkout() } }
        }
        .onAppear {
            isSceneActive = scenePhase == .active
        }
        .onChange(of: scenePhase) { _, phase in
            isSceneActive = phase == .active
            if phase == .active {
                Task { await viewModel.load() }
            } else {
                composition.reviewPrompts?.cancelPendingPrompt()
            }
        }
        .onChange(of: activeWorkout != nil) { _, isActive in
            if isActive { composition.reviewPrompts?.cancelPendingPrompt() }
        }
        .onChange(of: path) { _, value in
            if value.isEmpty { Task { await viewModel.load() } }
        }
        .fullScreenCover(
            isPresented: Binding(get: { activeWorkout != nil }, set: { if !$0 { dismissWorkout() } }),
            onDismiss: {
                composition.reviewPrompts?.schedulePromptIfEligible {
                    activeWorkout == nil && isSceneActive && !recoveryError
                }
            },
            content: {
                if let activeWorkout {
                    ActiveWorkoutRootView(
                        composition: composition,
                        viewModel: activeWorkout,
                        deepLinkRouter: deepLinkRouter,
                        onEnd: dismissWorkout
                    )
                    .interactiveDismissDisabled()
                }
            }
        )
    }

    private func restoreWorkout() async {
        guard !didRestore else { return }
        do {
            if let snapshot = try await viewModel.loadActiveWorkout() {
                activeWorkout = composition.active(workoutID: snapshot.workout.id, recovery: snapshot)
            }
            didRestore = true
        } catch { recoveryError = true }
    }

    private func isSmartWorkout(_ id: UUID) -> Bool {
        viewModel.workouts.first(where: { $0.id == id })?.mode == WorkoutMode.smart.rawValue
    }

    private func editWorkout(_ id: UUID?) {
        guard let id else { path.append(.sessionBuilder(workoutID: nil)); return }
        if isSmartWorkout(id) {
            path.append(.smart(workoutID: id, opensPreview: false))
        } else {
            path.append(.sessionBuilder(workoutID: id))
        }
    }

    private func startWorkout(_ id: UUID) {
        activeWorkout = composition.active(workoutID: id)
    }

    private func openWorkoutOverview(_ id: UUID) {
        if isSmartWorkout(id) {
            path.append(.smart(workoutID: id, opensPreview: true))
        } else {
            activeWorkout = composition.active(workoutID: id)
        }
    }

    private func dismissWorkout() {
        if let activeWorkout, activeWorkout.saveState == .saved {
            onSessionSaved()
            composition.reviewPrompts?.recordCompletedSession(id: activeWorkout.sessionID)
        }
        activeWorkout?.cleanup()
        activeWorkout = nil
        deepLinkRouter.dismissActiveWorkoutExercise()
        Task { await viewModel.load() }
    }
}
