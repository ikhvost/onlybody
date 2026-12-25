import SwiftUI

struct ActiveWorkoutSessionList: View {
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    let makeMovement: (ExerciseSnapshot) -> MovementDetailViewModel
    let onClose: () -> Void
    let onEnd: () -> Void
    @State private var dragLocation: CGPoint?
    @State private var openedCardID: UUID?
    @State private var replacementItem: WorkoutItemSnapshot?
    @State private var showsAddExercise = false
    @State private var removalItem: WorkoutItemSnapshot?
    @State private var showsMuscles = false

    var body: some View {
        VStack(spacing: Theme.space0) {
            NavBarView {
                if !viewModel.hasStarted {
                    Button(action: onClose) {
                        ChevronIcon(isBack: true).frame(width: Theme.touchSize, height: Theme.touchSize)
                    }.accessibilityLabel(Text(.uiBack)).accessibilityIdentifier("active.back")
                }
            } trailing: {
                Button(viewModel.hasStarted ? locale.string(.uiWorkoutResume) : locale.string(.uiDesignStart)) {
                    openedCardID = nil
                    if viewModel.hasStarted { viewModel.resume() } else { viewModel.beginSession() }
                }
                .font(Theme.fontSans(Theme.typeMeta, .bold)).foregroundStyle(Theme.accentDark)
                .padding(.horizontal, Theme.space12).frame(minHeight: Theme.touchSize)
                .background(Theme.accent, in: .capsule)
                .disabled(viewModel.allSetsCompleted || viewModel.hasInvalidNumbers)
                .accessibilityIdentifier(viewModel.hasStarted ? "active.resume" : "active.start")
            }
            if viewModel.hasStarted {
                Text(Duration.seconds(viewModel.elapsedSeconds), format: .time(pattern: .minuteSecond(padMinuteToLength: 2)))
                    .font(Theme.fontMono(Theme.typeMeta)).foregroundStyle(Theme.text2)
                    .padding(.vertical, Theme.space8)
            }
            CompactRestTimerView(viewModel: viewModel)
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.space12) {
                    Text(.uiWorkoutToday).font(Theme.fontSans(Theme.type13)).foregroundStyle(Theme.text2)
                    Text(viewModel.workoutName).font(Theme.fontSans(Theme.typeHeading, .bold))
                    Button(locale.string(.uiWorkoutMuscles)) {
                        openedCardID = nil
                        showsMuscles = true
                    }
                        .font(Theme.fontSans(Theme.typeMeta, .semibold)).foregroundStyle(Theme.accent)
                        .frame(minHeight: Theme.touchSize)
                        .accessibilityIdentifier("active.muscles")
                    Text(.uiWorkoutSessionOnly).font(Theme.fontSans(Theme.type13)).foregroundStyle(Theme.text2)
                    if viewModel.allSetsCompleted {
                        Text(.uiWorkoutReady).foregroundStyle(Theme.accent)
                            .padding(Theme.cardInset).background(Theme.accentDim, in: .rect(cornerRadius: Theme.cornerRadius))
                    }
                    ExerciseReorderStack(items: viewModel.items, spacing: Theme.space12,
                                         isEnabled: !viewModel.hasInvalidNumbers && openedCardID == nil,
                                         dragLocation: $dragLocation, onMove: viewModel.moveExercise) { item, handle in
                        if let index = viewModel.items.firstIndex(where: { $0.id == item.id }) {
                            ActiveWorkoutSwipeCard(
                                viewModel: viewModel,
                                item: item,
                                index: index,
                                reorderHandle: handle,
                                isReordering: dragLocation != nil,
                                openedCardID: $openedCardID,
                                onReplace: { replacementItem = item },
                                onRemove: { removalItem = item }
                            )
                        }
                    }
                    Button {
                        openedCardID = nil
                        showsAddExercise = true
                    } label: {
                        HStack(spacing: Theme.space8) {
                            PlusIcon(color: Theme.text, size: Theme.typeMeta)
                            Text(.uiAddMovement)
                                .font(Theme.fontSans(Theme.typeBody, .medium))
                                .foregroundStyle(Theme.text)
                        }
                        .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
                        .background(Theme.surface2, in: .capsule)
                    }
                    .buttonStyle(PressableButtonStyle(animates: false))
                    .disabled(!viewModel.canAddExercise)
                    .opacity(viewModel.canAddExercise ? 1 : Theme.disabledControlOpacity)
                    .accessibilityIdentifier("active.exercise.add")
                }
                .padding(Theme.horizontalPadding)
            }
            .scrollIndicators(.hidden)
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { openedCardID = nil }
            }
            .onChange(of: dragLocation != nil) { _, dragging in
                if dragging { openedCardID = nil }
            }
            .modifier(ExerciseReorderAutoScroll(location: $dragLocation))
            if viewModel.hasStarted {
                PrimaryButton(title: locale.string(.uiEndWorkout)) {
                    openedCardID = nil
                    onEnd()
                }
                .accessibilityIdentifier("active.end").padding(Theme.cardInset).background(Theme.bg)
            }
        }
        .background(BackActionSwipeBridge(isEnabled: !viewModel.hasStarted && openedCardID == nil, onBack: onClose).allowsHitTesting(false))
        .sheet(item: $replacementItem) { item in
            ActiveWorkoutExercisePickerView(viewModel: viewModel, makeMovement: makeMovement, title: .uiWorkoutReplace) {
                viewModel.replaceExercise(item.id, with: $0)
            }
            .presentationDetents([.large]).presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $showsAddExercise) {
            ActiveWorkoutExercisePickerView(viewModel: viewModel, makeMovement: makeMovement, title: .uiAddMovement) {
                _ = viewModel.addExercise($0)
            }
            .presentationDetents([.large]).presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: $showsMuscles) {
            ActiveWorkoutMusclesSheet(viewModel: viewModel)
        }
        .alert(
            locale.string(.uiDesignRemoveQuestion),
            isPresented: Binding(get: { removalItem != nil }, set: { if !$0 { removalItem = nil } }),
            presenting: removalItem
        ) { item in
            Button(locale.string(.uiDesignRemoveExercise), role: .destructive) {
                viewModel.removeExercise(item.id)
            }
            Button(locale.string(.uiCancel), role: .cancel) {}
        }
    }
}
