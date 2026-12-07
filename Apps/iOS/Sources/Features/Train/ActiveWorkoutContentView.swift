import SwiftUI

struct ActiveWorkoutContentView: View {
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    let onGuide: () -> Void
    let onHistory: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var isTitleFocused: Bool
    @FocusState private var focusedField: WorkoutSetField?
    @State private var scrollPosition = ScrollPosition(idType: String.self)
    @State private var editedItemID: UUID?
    @State private var openedRowID: String?

    var body: some View {
        VStack(spacing: Theme.space0) {
            NavBarView {
                Button { dismissInteractions(); viewModel.showList() } label: {
                    ChevronIcon(isBack: true).frame(width: Theme.touchSize, height: Theme.touchSize)
                }
                .accessibilityLabel(Text(.uiBackToWorkout))
                .accessibilityIdentifier("active.list").disabled(viewModel.hasInvalidNumbers)
            } trailing: {
                Text(Duration.seconds(viewModel.elapsedSeconds), format: .time(pattern: .minuteSecond(padMinuteToLength: 2)))
                    .font(Theme.fontMono(Theme.typeMeta)).accessibilityIdentifier("active.elapsed")
            }
            CompactRestTimerView(viewModel: viewModel)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.space12) {
                    Text(viewModel.hasStarted ? (viewModel.completedSetsForCurrent == viewModel.currentSetsTotal ? .uiWorkoutCompleted
                         : viewModel.currentItemID == viewModel.viewedItemID
                         ? .uiWorkoutCurrent : .uiWorkoutUpcoming) : .uiWorkoutPreview)
                        .font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                    Text(CatalogLocalization.exercise(viewModel.currentExerciseName, locale: locale))
                        .font(Theme.fontSans(Theme.typeExercise, .bold))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($isTitleFocused)
                    Text(targetSubtitle)
                        .font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                    if viewModel.smartConfiguration != nil, let rule = viewModel.currentItem?.exercise?.smartMetadata?.repetitionRule, rule != .total {
                        Text(rule.label(locale: locale)).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.accent)
                    }
                    ActiveWorkoutExerciseActions(canShowGuide: viewModel.currentItem?.exercise != nil,
                                                 canShowHistory: !viewModel.currentExerciseName.isEmpty,
                                                 onGuide: { dismissInteractions(); onGuide() },
                                                 onHistory: { dismissInteractions(); onHistory() }).disabled(viewModel.hasInvalidNumbers)
                    if !viewModel.showsWeight {
                        GhostButton(title: locale.string(.uiDesignAddWeight), action: viewModel.revealWeight)
                            .accessibilityIdentifier("active.addWeight")
                    }
                    ActiveWorkoutHoldTimerView(viewModel: viewModel, onDismissKeyboard: dismissKeyboard)
                    HStack(spacing: Theme.space10) {
                        Text(.uiWorkoutSet).frame(width: Theme.touchSize)
                        Text(viewModel.isCurrentExerciseTimed ? .uiSecondsShort : .uiReps).frame(maxWidth: .infinity)
                        if viewModel.showsWeight { Text(viewModel.weightUnitSymbol).frame(maxWidth: .infinity) }
                        CheckIcon().frame(width: Theme.stepSize)
                            .accessibilityHidden(true)
                    }.font(Theme.fontSans(Theme.type13)).foregroundStyle(Theme.text2)
                    ForEach(viewModel.setPresentations) { presentation in
                        ActiveWorkoutSwipeRow(viewModel: viewModel, presentation: presentation,
                                              focusedField: $focusedField, openedRowID: $openedRowID,
                                              onDismissKeyboard: dismissKeyboard) {
                            dismissInteractions()
                            editedItemID = nil
                            withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
                                viewModel.removeSet(presentation.setID)
                            }
                        }
                        .id(presentation.id)
                    }
                    if viewModel.hasStarted {
                        ActiveWorkoutSetActions(viewModel: viewModel) {
                            updateSets { _ = viewModel.addSet() }
                        }
                        .id("active.set.actions")
                    }
                    if viewModel.hasInvalidNumbers {
                        Text(.uiDesignNumberError).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.danger)
                    }
                }
                .scrollTargetLayout()
                .padding(Theme.horizontalPadding)
            }
            .scrollPosition($scrollPosition)
            .scrollIndicators(.hidden).scrollDismissesKeyboard(.interactively)
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { openedRowID = nil }
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentSize.height + geometry.contentInsets.top + geometry.contentInsets.bottom - geometry.containerSize.height
            } action: { _, overflow in
                guard editedItemID == viewModel.viewedItemID, editedItemID != nil else { return }
                editedItemID = nil
                withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
                    if overflow > 0 {
                        scrollPosition.scrollTo(id: "active.set.actions", anchor: .bottom)
                    } else {
                        scrollPosition.scrollTo(edge: .top)
                    }
                }
            }
        }
        .background(KeyboardOutsideTapBridge(isEnabled: focusedField != nil, onDismiss: dismissKeyboard).allowsHitTesting(false))
        .background(BackActionSwipeBridge(isEnabled: !viewModel.hasInvalidNumbers && openedRowID == nil,
                                         startWidth: Theme.setBackSwipeStartWidth, onBack: viewModel.showList).allowsHitTesting(false))
        .onChange(of: focusedField) { old, new in
            if let old { viewModel.endNumberEditing(old) }
            if let new { viewModel.beginNumberEditing(new) }
        }
        .onDisappear(perform: dismissInteractions)
        .id(viewModel.viewedItemID)
        .onChange(of: viewModel.viewedItemID) { _, _ in
            editedItemID = nil
            openedRowID = nil
            scrollPosition = ScrollPosition(idType: String.self)
        }
        .task(id: viewModel.viewedItemID) {
            guard voiceOverEnabled else { return }
            try? await Task.sleep(for: .milliseconds(350))
            isTitleFocused = true
        }
    }

    private var targetSubtitle: String {
        guard viewModel.currentTargetReps > 0 else { return locale.string(.uiMaxHold) }
        return locale.string(viewModel.isCurrentExerciseTimed
            ? .uiTargetSeconds(viewModel.currentTargetReps)
            : .uiTargetReps(viewModel.currentTargetReps))
    }

    private func updateSets(_ update: () -> Void) {
        dismissInteractions()
        let itemID = viewModel.viewedItemID
        let previousCount = viewModel.currentSetsTotal
        withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
            update()
        }
        editedItemID = viewModel.currentSetsTotal != previousCount ? itemID : nil
    }

    private func dismissInteractions() {
        openedRowID = nil
        dismissKeyboard()
    }

    private func dismissKeyboard() {
        let previous = focusedField
        focusedField = nil
        if let previous { viewModel.endNumberEditing(previous) }
    }

}
