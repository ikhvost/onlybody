import SwiftUI

struct LogMuscleVolumeCardContent: View {
    let summary: MuscleVolumeSummary
    let selectedPeriod: MuscleVolumePeriod
    let selectedMuscle: MuscleGroup?
    @Binding var showsAll: Bool
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        if summary.hasActivity {
            LogMuscleHeatmapLegend(hasSupportingOnly: !summary.supportingOnlyEntries.isEmpty)

            if !summary.primaryEntries.isEmpty {
                LogMuscleBreakdownList(
                    entries: summary.primaryEntries,
                    maxPrimarySets: summary.maxPrimarySets,
                    selectedMuscle: selectedMuscle,
                    showsAll: $showsAll,
                    onSelectMuscle: onSelectMuscle
                )
            }

            if !summary.supportingOnlyEntries.isEmpty {
                LogSupportingMusclesRow(
                    entries: summary.supportingOnlyEntries,
                    selectedMuscle: selectedMuscle,
                    onSelectMuscle: onSelectMuscle
                )
            }
        } else {
            Text(selectedPeriod == .week ? .uiMuscleVolumeEmptyWeek : .uiMuscleVolumeEmptyMonth)
                .font(Theme.fontSans(Theme.typeMeta))
                .foregroundStyle(Theme.text2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("log.muscleVolume.empty")
        }
    }
}
