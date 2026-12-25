import SwiftUI

struct WatchHoldView: View {
    let state: WatchWorkoutState
    let isLuminanceReduced: Bool
    let onStartHold: () -> Void
    let onStopHold: () -> Void

    var body: some View {
        VStack(spacing: Theme.space8) {
            VStack(spacing: Theme.space2) {
                Text(state.exerciseName)
                    .font(Theme.fontSans(Theme.type14, .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if state.totalSets > 0 {
                    Text(state.displayLocale.string(.uiWatchSetCounter(state.setNumber, state.totalSets)))
                        .font(Theme.fontMono(Theme.type11))
                        .foregroundStyle(Theme.accent)
                }
            }

            if state.hold.phase != .idle, let startDate = state.hold.holdStartDate {
                TimelineView(.periodic(from: .now, by: isLuminanceReduced ? 1 : 0.25)) { context in
                    let delta = context.date.timeIntervalSince(startDate)
                    if delta < 0 {
                        let prep = max(1, Int(ceil(-delta)))
                        Text(prep, format: .number)
                            .font(Theme.fontMono(Theme.type38, .bold))
                            .foregroundStyle(Theme.accent)
                    } else {
                        let elapsed = max(0, Int(floor(delta)))
                        Text("\(elapsed) \(state.displayLocale.string(.uiSec))")
                            .font(Theme.fontMono(Theme.type28, .bold))
                            .foregroundStyle(elapsed >= state.hold.targetSeconds && state.hold.targetSeconds > 0 ? Theme.accent : Theme.text)
                    }
                }

                Spacer(minLength: Theme.space2)

                Button(action: onStopHold) {
                    Text(state.displayLocale.string(.uiHoldStop))
                        .font(Theme.fontSans(Theme.type15, .semibold))
                        .foregroundStyle(Theme.accentDark)
                        .frame(maxWidth: .infinity)
                        .frame(height: Theme.space36)
                        .background(Theme.accent)
                        .clipShape(.rect(cornerRadius: Theme.buttonRadius))
                }
                .buttonStyle(.plain)
                .disabled(isLuminanceReduced)
            } else {
                Text("\(state.reps) \(state.displayLocale.string(.uiSec))")
                    .font(Theme.fontMono(Theme.type28, .bold))
                    .foregroundStyle(Theme.text)

                Spacer(minLength: Theme.space2)

                Button(action: onStartHold) {
                    Text(state.displayLocale.string(.uiHoldStart))
                        .font(Theme.fontSans(Theme.type15, .semibold))
                        .foregroundStyle(Theme.accentDark)
                        .frame(maxWidth: .infinity)
                        .frame(height: Theme.space36)
                        .background(Theme.accent)
                        .clipShape(.rect(cornerRadius: Theme.buttonRadius))
                }
                .buttonStyle(.plain)
                .disabled(isLuminanceReduced)
            }
        }
    }
}
