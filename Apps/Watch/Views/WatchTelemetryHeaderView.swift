import SwiftUI

struct WatchTelemetryHeaderView: View {
    let startedAt: Date
    let heartRateBPM: Double?
    let activeEnergyKcal: Double?
    let locale: Locale

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: 1)) { context in
            let elapsed = max(0, Int(context.date.timeIntervalSince(startedAt)))
            HStack(spacing: Theme.space8) {
                Text(formattedElapsed(elapsed))
                    .font(Theme.fontMono(Theme.type12, .medium))
                    .foregroundStyle(Theme.text2)

                Spacer(minLength: Theme.space2)

                if let heartRateBPM {
                    HStack(spacing: Theme.space2) {
                        Image(systemName: "heart.fill")
                            .font(Theme.fontSans(Theme.type10))
                            .foregroundStyle(Theme.danger)
                        Text(Int(heartRateBPM.rounded()), format: .number)
                            .font(Theme.fontMono(Theme.type12, .medium))
                            .foregroundStyle(Theme.text)
                    }
                    .accessibilityLabel("\(Int(heartRateBPM.rounded())) \(locale.string(.uiWatchBpmUnit))")
                }

                if let activeEnergyKcal {
                    Text("\(Int(activeEnergyKcal.rounded())) \(locale.string(.uiWatchKcalUnit))")
                        .font(Theme.fontMono(Theme.type11))
                        .foregroundStyle(Theme.text3)
                        .lineLimit(1)
                }
            }
        }
    }

    private func formattedElapsed(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remaining = seconds % 60
        return "\(minutes):\(remaining < 10 ? "0" : "")\(remaining)"
    }
}
