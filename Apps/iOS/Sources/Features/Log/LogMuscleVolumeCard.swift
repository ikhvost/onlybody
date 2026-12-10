import SwiftUI

struct LogMuscleVolumeCard: View {
    @Environment(\.locale) private var locale
    @State private var showsAllMuscles = false

    let summary: MuscleVolumeSummary
    let selectedPeriod: MuscleVolumePeriod
    let selectedMuscle: MuscleGroup?
    let onSelectPeriod: (MuscleVolumePeriod) -> Void
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space10) {
            HStack {
                MonoLabel(text: locale.string(.uiMuscleVolume), size: Theme.typeMeta, color: Theme.text3, tracking: 1)
                Spacer()
                if summary.hasActivity {
                    Text(.uiCompletionSetsCount(summary.totalSets))
                        .font(Theme.fontMono(Theme.typeMeta, .medium))
                        .foregroundStyle(Theme.text2)
                }
            }

            VStack(alignment: .leading, spacing: Theme.space14) {
                LogMusclePeriodPicker(selectedPeriod: selectedPeriod, onSelect: onSelectPeriod)

                HStack(spacing: Theme.space0) {
                    Text(.uiFront).frame(maxWidth: .infinity)
                    Text(.uiRearView).frame(maxWidth: .infinity)
                }
                .font(Theme.fontSans(Theme.typeMeta))
                .foregroundStyle(Theme.text2)

                MuscleAnatomyView(
                    volumeSummary: summary,
                    highlightedMuscle: selectedMuscle,
                    image: Image(.muscleAnatomy)
                )
                .frame(maxHeight: Theme.muscleVolumeAnatomyMaxHeight)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(diagramDescription)
                .accessibilityIdentifier("log.muscleVolume.diagram")

                if summary.hasActivity {
                    LogMuscleHeatmapLegend(hasSupportingOnly: !summary.supportingOnlyEntries.isEmpty)

                    if !summary.primaryEntries.isEmpty {
                        LogMuscleBreakdownList(
                            entries: summary.primaryEntries,
                            maxPrimarySets: summary.maxPrimarySets,
                            selectedMuscle: selectedMuscle,
                            showsAll: $showsAllMuscles,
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
            .padding(Theme.cardInset)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .strokeBorder(Theme.border, lineWidth: Theme.dividerThickness)
            }
        }
        .onChange(of: selectedPeriod) { _, _ in
            showsAllMuscles = false
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("log.muscleVolume")
    }

    private var diagramDescription: String {
        var parts = [locale.string(.uiMuscleGroupsFrontAndBackViews)]
        if !summary.hasActivity {
            let emptyText = selectedPeriod == .week
                ? locale.string(.uiMuscleVolumeEmptyWeek)
                : locale.string(.uiMuscleVolumeEmptyMonth)
            parts.append(emptyText)
            return parts.joined(separator: ". ")
        }
        if !summary.primaryEntries.isEmpty {
            let details = summary.primaryEntries.map { entry in
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                let sets = locale.string(.uiCompletionSetsCount(entry.primarySets))
                return "\(name) \(sets)"
            }.joined(separator: ", ")
            parts.append("\(locale.string(.uiPrimary)): \(details)")
        }
        if !summary.supportingOnlyEntries.isEmpty {
            let details = summary.supportingOnlyEntries.map { entry in
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                let sets = locale.string(.uiCompletionSetsCount(entry.secondarySets))
                return "\(name) \(sets)"
            }.joined(separator: ", ")
            parts.append("\(locale.string(.uiSecondary)): \(details)")
        }
        return parts.joined(separator: ". ")
    }
}
