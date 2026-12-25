import SwiftUI

struct LogMuscleFreshnessLegend: View {
    @Environment(\.locale) private var locale

    var body: some View {
        FlowLayout(spacing: Theme.space12) {
            ForEach(
                [
                    (MuscleFreshnessStatus.fatigued, locale.string(.uiMuscleFreshnessStatusFatigued)),
                    (MuscleFreshnessStatus.recovering, locale.string(.uiMuscleFreshnessStatusRecovering)),
                    (MuscleFreshnessStatus.ready, locale.string(.uiMuscleFreshnessStatusReady)),
                ],
                id: \.0
            ) { status, title in
                HStack(spacing: Theme.space6) {
                    LogMuscleFreshnessMarker(status: status)
                    Text(title)
                        .font(Theme.fontSans(Theme.type12))
                        .foregroundStyle(Theme.text3)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
