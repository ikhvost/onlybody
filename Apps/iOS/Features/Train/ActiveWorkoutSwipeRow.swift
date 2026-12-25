import SwiftUI

struct ActiveWorkoutSwipeRow: View {
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    let presentation: ActiveWorkoutSetPresentation
    var focusedField: FocusState<WorkoutSetField?>.Binding
    @Binding var openedRowID: String?
    let onDismissKeyboard: () -> Void
    let onRemove: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var translation: CGFloat = 0
    @State private var isArmed = false

    var body: some View {
        let isOpen = openedRowID == presentation.id
        let canRemove = viewModel.canRemoveSet(presentation.setID)
        let reveal = max(0, (isOpen ? Theme.setSwipeActionWidth : 0) + translation)
        ZStack(alignment: .trailing) {
            if canRemove, isOpen || reveal > 0 {
                Button(role: .destructive, action: onRemove) {
                    TrashIcon(color: Theme.bg)
                        .frame(width: max(Theme.setSwipeActionWidth, reveal))
                        .frame(maxHeight: .infinity)
                        .background(Theme.danger, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("active.set.\(presentation.setID.index).delete")
                .accessibilityLabel(Text(.uiRemoveSetNumber(presentation.setID.index + 1)))
            }
            ActiveWorkoutSetRow(viewModel: viewModel, setID: presentation.setID, focusedField: focusedField,
                                onDismissKeyboard: onDismissKeyboard)
                .background(Theme.bg)
                .offset(x: -reveal)
        }
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("active.set.\(presentation.setID.index).row")
        .accessibilityActions {
            if canRemove {
                Button(locale.string(.uiRemoveSetNumber(presentation.setID.index + 1)), action: onRemove)
            }
        }
        .background {
            WorkoutSetSwipeBridge(isEnabled: canRemove, isOpen: isOpen) {
                onDismissKeyboard()
                if !isOpen { openedRowID = nil }
            } onChanged: { distance, width in
                translation = min(distance, width)
                isArmed = (isOpen ? Theme.setSwipeActionWidth : 0) + distance >= width * Theme.setFullSwipeFraction
            } onEnded: { distance, width in
                let finalOffset = (isOpen ? Theme.setSwipeActionWidth : 0) + distance
                if finalOffset >= width * Theme.setFullSwipeFraction {
                    translation = 0
                    onRemove()
                } else {
                    withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
                        openedRowID = finalOffset > Theme.setSwipeActionWidth / 2 ? presentation.id : nil
                        translation = 0
                    }
                }
                isArmed = false
            } onClose: {
                withAnimation(reduceMotion ? nil : Theme.setEditingAnimation) {
                    openedRowID = nil
                    translation = 0
                    isArmed = false
                }
            }
            .allowsHitTesting(false)
        }
        .onChange(of: canRemove) { _, allowed in
            if !allowed { translation = 0; isArmed = false }
            if !allowed, isOpen { openedRowID = nil }
        }
        .onChange(of: focusedField.wrappedValue) { _, field in
            if field != nil { openedRowID = nil }
        }
        .animation(reduceMotion ? nil : Theme.setEditingAnimation, value: isOpen)
        .sensoryFeedback(.selection, trigger: isArmed) { _, armed in armed }
    }
}
