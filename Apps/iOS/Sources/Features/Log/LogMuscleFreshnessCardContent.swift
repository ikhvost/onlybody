import SwiftUI

struct LogMuscleFreshnessCardContent: View {
    let summary: MuscleFreshnessSummary
    let selectedMuscle: MuscleGroup?
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        if summary.hasTrainedMuscles {
            LogMuscleFreshnessLegend()
            LogMuscleFreshnessChips(
                entries: summary.trainedEntries,
                selectedMuscle: selectedMuscle,
                onSelectMuscle: onSelectMuscle
            )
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
