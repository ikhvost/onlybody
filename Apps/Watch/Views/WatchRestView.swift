import SwiftUI

struct WatchRestView: View {
    let deadline: Date
    let exerciseName: String
    let setNumber: Int
    let totalSets: Int
    let locale: Locale
    let isLuminanceReduced: Bool
    let onExtendRest: () -> Void
    let onSkipRest: () -> Void

    var body: some View {
        VStack(spacing: Theme.space6) {
            Spacer(minLength: Theme.space2)

            Text(locale.string(.uiRest))
                .font(Theme.fontSans(Theme.type12, .semibold))
                .foregroundStyle(Theme.accent)

            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                Text(formattedSeconds(remaining))
                    .font(Theme.fontMono(Theme.type38, .bold))
                    .foregroundStyle(Theme.text)
            }

            if !exerciseName.isEmpty {
                HStack(spacing: Theme.space4) {
                    Text(exerciseName)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if totalSets > 0 {
                        Text(locale.string(.uiWatchSetCounter(setNumber, totalSets)))
                            .foregroundStyle(Theme.accent)
                    }
                }
                .font(Theme.fontSans(Theme.type11))
                .foregroundStyle(Theme.text2)
            }

            Spacer(minLength: Theme.space2)

            HStack(spacing: Theme.space6) {
                Button(action: onExtendRest) {
                    Text(locale.string(.uiWatchPlusFifteenSeconds))
                        .font(Theme.fontMono(Theme.type13, .semibold))
                        .foregroundStyle(Theme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, Theme.space6)
                        .frame(maxWidth: .infinity)
                        .frame(height: Theme.space36)
                        .background(Theme.surface)
                        .clipShape(.capsule)
                }
                .buttonStyle(.plain)
                .disabled(isLuminanceReduced)

                Button(action: onSkipRest) {
                    Text(locale.string(.uiWatchSkip))
                        .font(Theme.fontSans(Theme.type13, .semibold))
                        .foregroundStyle(Theme.accentDark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, Theme.space6)
                        .frame(maxWidth: .infinity)
                        .frame(height: Theme.space36)
                        .background(Theme.accent)
                        .clipShape(.capsule)
                }
                .buttonStyle(.plain)
                .disabled(isLuminanceReduced)
            }
        }
    }

    private func formattedSeconds(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remaining = seconds % 60
        return "\(minutes):\(remaining < 10 ? "0" : "")\(remaining)"
    }
}
