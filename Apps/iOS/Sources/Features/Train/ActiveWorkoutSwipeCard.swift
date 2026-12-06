import SwiftUI

struct ActiveWorkoutSwipeCard: View {
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    let item: WorkoutItemSnapshot
    let index: Int
    let reorderHandle: ExerciseReorderHandle
    let isReordering: Bool
    @Binding var openedCardID: UUID?
    let onReplace: () -> Void
    let onRemove: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var translation: CGFloat = 0
    @State private var isArmed = false

    var body: some View {
        let isOpen = openedCardID == item.id
        let canRemove = viewModel.canRemoveExercise(item.id) && !viewModel.hasInvalidNumbers && !isReordering
        let reveal = max(0, (isOpen ? Theme.setSwipeActionWidth : 0) + translation)
        ZStack(alignment: .trailing) {
            if canRemove, isOpen || reveal > 0 {
                Button(role: .destructive) {
                    close()
                    onRemove()
                } label: {
                    TrashIcon(color: Theme.bg)
                        .frame(width: max(Theme.setSwipeActionWidth, reveal))
                        .frame(maxHeight: .infinity)
                        .background(Theme.danger, in: .rect(cornerRadius: Theme.cornerRadius))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("active.exercise.\(index).remove")
                .accessibilityLabel(Text(.uiDesignRemoveExercise))
            }
            ActiveWorkoutSessionCard(
                viewModel: viewModel,
                item: item,
                index: index,
                reorderHandle: reorderHandle,
                onReplace: { openedCardID = nil; onReplace() }
            )
            .offset(x: -reveal)
        }
        .clipShape(.rect(cornerRadius: Theme.cornerRadius))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("active.exercise.\(index).card")
        .accessibilityActions {
            if canRemove {
                Button(locale.string(.uiDesignRemoveExercise)) {
                    close()
                    onRemove()
                }
            }
        }
        .background {
            WorkoutSetSwipeBridge(isEnabled: canRemove, isOpen: isOpen) {
                if !isOpen { openedCardID = nil }
            } onChanged: { distance, width in
                translation = min(distance, width)
                isArmed = (isOpen ? Theme.setSwipeActionWidth : 0) + distance >= width * Theme.setFullSwipeFraction
            } onEnded: { distance, width in
                let finalOffset = (isOpen ? Theme.setSwipeActionWidth : 0) + distance
                if finalOffset >= width * Theme.setFullSwipeFraction {
                    close()
                    onRemove()
                } else {
                    withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
                        openedCardID = finalOffset > Theme.setSwipeActionWidth / 2 ? item.id : nil
                        translation = 0
                    }
                }
                isArmed = false
            } onClose: {
                close()
            }
            .allowsHitTesting(false)
        }
        .onChange(of: canRemove) { _, allowed in
            if !allowed { translation = 0; isArmed = false }
            if !allowed, isOpen { openedCardID = nil }
        }
        .animation(reduceMotion ? nil : Theme.setEditingAnimation, value: isOpen)
        .sensoryFeedback(.selection, trigger: isArmed) { _, armed in armed }
    }

    private func close() {
        withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
            openedCardID = nil
            translation = 0
            isArmed = false
        }
    }
}
