import SwiftUI

struct ActiveWorkoutSetActions: View {
    let viewModel: ActiveWorkoutViewModel
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: Theme.space12) {
            Spacer(minLength: Theme.space0)
            Button(action: onAdd) {
                Text(.uiAddSet)
            }
            .buttonStyle(ActiveWorkoutAddSetButtonStyle())
            .accessibilityLabel(String(localized: .uiAddSet))
            .accessibilityIdentifier("active.set.add")
            .disabled(!viewModel.canAddSet)
            .opacity(viewModel.canAddSet ? 1 : Theme.disabledControlOpacity)
        }
    }
}
