import SwiftUI

struct ExerciseReorderHandle: View {
    @Environment(\.locale) private var locale
    let position: Int
    var totalCount: Int = 1
    let onLift: () -> Void
    let onDrag: (CGPoint, CGPoint) -> Void
    let onEnd: () -> Void
    let onCancel: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void
    @GestureState private var isTouching = false

    var body: some View {
        ReorderIcon()
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .contentShape(.rect)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(.uiWorkoutReorder))
            .accessibilityValue(Text(position, format: .number))
            .accessibilityActions {
                if position > 1 {
                    Button(locale.string(.uiMoveUp), action: onMoveUp)
                }
                if position < totalCount {
                    Button(locale.string(.uiMoveDown), action: onMoveDown)
                }
            }
            .gesture(
                LongPressGesture(minimumDuration: Theme.exerciseLiftDelay)
                    .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
                    .updating($isTouching) { _, touching, _ in touching = true }
                    .onChanged { value in
                        guard case .second(true, let drag) = value else { return }
                        onLift()
                        if let drag { onDrag(drag.startLocation, drag.location) }
                    }
                    .onEnded { _ in onEnd() }
            )
            .onChange(of: isTouching) { _, touching in
                if !touching { onCancel() }
            }
    }
}
