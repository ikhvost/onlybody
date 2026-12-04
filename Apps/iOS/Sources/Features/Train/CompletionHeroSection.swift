import SwiftUI

struct CompletionHeroSection: View {
    @Environment(\.locale) private var locale
    let workoutName: String
    let elapsedString: String
    let durationDeltaSeconds: Int?
    let saveState: SessionSaveState
    let statusText: String

    var body: some View {
        VStack(spacing: Theme.space10) {
            if !workoutName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                MonoLabel(
                    text: workoutName.uppercased(with: locale),
                    size: Theme.type13,
                    color: Theme.text3,
                    tracking: 1.2
                )
                .multilineTextAlignment(.center)
            }

            Text(.uiSessionComplete)
                .font(Theme.fontSans(Theme.type28, .bold))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.center)

            Text(elapsedString)
                .font(Theme.fontMono(Theme.type72, .medium))
                .foregroundStyle(Theme.accent)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            if let deltaText {
                Text(deltaText)
                    .font(Theme.fontSans(Theme.type13, .medium))
                    .foregroundStyle(isFasterDelta ? Theme.accent : Theme.text2)
                    .padding(.horizontal, Theme.space12)
                    .padding(.vertical, Theme.space5)
                    .background(isFasterDelta ? Theme.accentDim : Theme.surface, in: .capsule)
                    .overlay {
                        Capsule().stroke(isFasterDelta ? Theme.accent.opacity(0.35) : Theme.border, lineWidth: 1)
                    }
            }

            HStack(spacing: Theme.space6) {
                if saveState == .saved {
                    CheckIcon(color: Theme.accent, size: Theme.type15)
                        .accessibilityHidden(true)
                }
                Text(statusText)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(saveState == .failed ? Theme.danger : Theme.text2)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("completion.status")
            }
            .padding(.top, Theme.space2)
        }
        .frame(maxWidth: .infinity)
    }

    private var isFasterDelta: Bool {
        (durationDeltaSeconds ?? 0) < 0
    }

    private var deltaText: String? {
        guard let durationDeltaSeconds, abs(durationDeltaSeconds) >= 5 else { return nil }
        let formatted = Duration.seconds(abs(durationDeltaSeconds)).formatted(
            .units(allowed: [.minutes, .seconds], width: .abbreviated).locale(locale)
        )
        return durationDeltaSeconds < 0
            ? locale.string(.uiCompletionDurationFaster(formatted))
            : locale.string(.uiCompletionDurationSlower(formatted))
    }
}
