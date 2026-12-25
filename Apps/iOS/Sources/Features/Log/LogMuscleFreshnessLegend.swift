import SwiftUI

struct LogMuscleFreshnessLegend: View {
    @Environment(\.locale) private var locale

    var body: some View {
        FlowLayout(spacing: Theme.space12) {
            ForEach(
                [
                    (MuscleFreshnessStatus.fatigued, locale.string(.uiMuscleFreshnessStatusFatigued), locale.string(.uiMuscleFreshnessLegendFatigued)),
                    (MuscleFreshnessStatus.recovering, locale.string(.uiMuscleFreshnessStatusRecovering), locale.string(.uiMuscleFreshnessLegendRecovering)),
                    (MuscleFreshnessStatus.ready, locale.string(.uiMuscleFreshnessStatusReady), locale.string(.uiMuscleFreshnessLegendReady)),
                ],
                id: \.0
            ) { status, title, range in
                HStack(spacing: Theme.space6) {
                    LogMuscleFreshnessMarker(status: status)
                    Text("\(title) · \(range)")
                        .font(Theme.fontSans(Theme.type12))
                        .foregroundStyle(Theme.text3)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
