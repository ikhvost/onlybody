import SwiftUI

/// System-rendered time continues while the app is suspended.
struct WorkoutActivityElapsed: View {
    let state: WorkoutActivityState
    let size: CGFloat
    let width: CGFloat

    var body: some View {
        if let startedAt = state.startedAt {
            Text(startedAt, style: .timer)
                .font(Theme.fontMono(size, .semibold))
                .foregroundStyle(Theme.accent)
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .minimumScaleFactor(Theme.activityCountdownMinimumScale)
                .frame(width: width, alignment: .trailing)
        }
    }
}
