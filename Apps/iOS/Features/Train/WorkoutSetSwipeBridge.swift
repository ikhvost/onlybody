import SwiftUI

/// Adds directional recognition to a row without intercepting fields or vertical scrolling.
struct WorkoutSetSwipeBridge: UIViewControllerRepresentable {
    let isEnabled: Bool
    let isOpen: Bool
    let onBegan: () -> Void
    let onChanged: (CGFloat, CGFloat) -> Void
    let onEnded: (CGFloat, CGFloat) -> Void
    let onClose: () -> Void

    func makeUIViewController(context: Context) -> WorkoutSetSwipeController { WorkoutSetSwipeController() }

    func updateUIViewController(_ controller: WorkoutSetSwipeController, context: Context) {
        controller.isEnabled = isEnabled
        controller.isOpen = isOpen
        controller.onBegan = onBegan
        controller.onChanged = onChanged
        controller.onEnded = onEnded
        controller.onClose = onClose
        controller.attach()
    }

    static func dismantleUIViewController(_ controller: WorkoutSetSwipeController, coordinator: ()) {
        controller.detach()
    }
}
