import SwiftUI

struct LogMuscleFreshnessCardContent: View {
    let summary: MuscleFreshnessSummary
    let selectedMuscle: MuscleGroup?
    @Binding var showsAll: Bool
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        if summary.hasTrainedMuscles {
            LogMuscleFreshnessLegend()
            LogMuscleFreshnessList(
                summary: summary,
                selectedMuscle: selectedMuscle,
                showsAll: $showsAll,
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
