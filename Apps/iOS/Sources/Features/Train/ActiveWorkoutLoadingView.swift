import SwiftUI

struct ActiveWorkoutLoadingView: View {
    @Environment(\.locale) private var locale
    var body: some View {
        VStack(spacing: Theme.space10) {
            ProgressView()
                .tint(Theme.accent)
            MonoLabel(text: locale.string(.uiPreparingWorkout), size: Theme.typeMeta, color: Theme.text3, tracking: 1)
        }
    }
}
