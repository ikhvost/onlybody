import SwiftUI

struct LogMuscleFreshnessCardContent: View {
    let summary: MuscleFreshnessSummary

    var body: some View {
        if summary.hasTrainedMuscles {
            LogMuscleFreshnessLegend()
            LogMuscleFreshnessChips(entries: summary.trainedEntries)
        } else {
            Text(.uiMuscleFreshnessEmpty)
                .font(Theme.fontSans(Theme.typeMeta))
                .foregroundStyle(Theme.text2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("log.muscleFreshness.empty")
        }
    }
}
