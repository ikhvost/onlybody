import SwiftUI

struct LogMuscleVolumeCard: View {
    @Environment(\.locale) private var locale
    @State private var showsAllMuscles = false

    let volumeSummary: MuscleVolumeSummary
    let freshnessSummary: MuscleFreshnessSummary
    let selectedMode: LogMuscleDisplayMode
    let selectedMuscle: MuscleGroup?
    let onSelectMode: (LogMuscleDisplayMode) -> Void
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space10) {
            HStack {
                MonoLabel(
                    text: locale.string(selectedMode == .freshness ? .uiMuscleFreshness : .uiMuscleVolume),
                    size: Theme.typeMeta,
                    color: Theme.text3,
                    tracking: 1
                )
                Spacer()
                if selectedMode == .freshness {
                    if freshnessSummary.hasTrainedMuscles {
                        Text(.uiMuscleFreshnessReadyCount(freshnessSummary.readyEntries.count))
                            .font(Theme.fontMono(Theme.typeMeta, .medium))
                            .foregroundStyle(Theme.text2)
                    }
                } else if volumeSummary.hasActivity {
                    Text(.uiCompletionSetsCount(volumeSummary.totalSets))
                        .font(Theme.fontMono(Theme.typeMeta, .medium))
                        .foregroundStyle(Theme.text2)
                }
            }

            VStack(alignment: .leading, spacing: Theme.space14) {
                LogMuscleModePicker(selectedMode: selectedMode, onSelect: onSelectMode)

                HStack(spacing: Theme.space0) {
                    Text(.uiFront).frame(maxWidth: .infinity)
                    Text(.uiRearView).frame(maxWidth: .infinity)
                }
                .font(Theme.fontSans(Theme.typeMeta))
                .foregroundStyle(Theme.text2)

                Group {
                    if selectedMode == .freshness {
                        MuscleAnatomyView(
                            freshnessSummary: freshnessSummary,
                            highlightedMuscle: selectedMuscle,
                            image: Image(.muscleAnatomy)
                        )
                    } else {
                        MuscleAnatomyView(
                            volumeSummary: volumeSummary,
                            highlightedMuscle: selectedMuscle,
                            image: Image(.muscleAnatomy)
                        )
                    }
                }
                .frame(maxHeight: Theme.muscleVolumeAnatomyMaxHeight)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(selectedMode == .freshness ? freshnessDiagramDescription : volumeDiagramDescription)
                .accessibilityIdentifier("log.muscleVolume.diagram")

                if selectedMode == .freshness {
                    LogMuscleFreshnessCardContent(
                        summary: freshnessSummary,
                        selectedMuscle: selectedMuscle,
                        showsAll: $showsAllMuscles,
                        onSelectMuscle: onSelectMuscle
                    )
                } else {
                    LogMuscleVolumeCardContent(
                        summary: volumeSummary,
                        selectedPeriod: selectedMode.volumePeriod ?? .week,
                        selectedMuscle: selectedMuscle,
                        showsAll: $showsAllMuscles,
                        onSelectMuscle: onSelectMuscle
                    )
                }
            }
            .padding(Theme.cardInset)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .strokeBorder(Theme.border, lineWidth: Theme.dividerThickness)
            }
        }
        .onChange(of: selectedMode) { _, _ in
            showsAllMuscles = false
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("log.muscleVolume")
    }

    private var volumeDiagramDescription: String {
        var parts = [locale.string(.uiMuscleGroupsFrontAndBackViews)]
        if !volumeSummary.hasActivity {
            let emptyText = selectedMode == .volumeWeek
                ? locale.string(.uiMuscleVolumeEmptyWeek)
                : locale.string(.uiMuscleVolumeEmptyMonth)
            parts.append(emptyText)
            return parts.joined(separator: ". ")
        }
        if !volumeSummary.primaryEntries.isEmpty {
            let details = volumeSummary.primaryEntries.map { entry in
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                let sets = locale.string(.uiCompletionSetsCount(entry.primarySets))
                return "\(name) \(sets)"
            }.joined(separator: ", ")
            parts.append("\(locale.string(.uiPrimary)): \(details)")
        }
        if !volumeSummary.supportingOnlyEntries.isEmpty {
            let details = volumeSummary.supportingOnlyEntries.map { entry in
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                let sets = locale.string(.uiCompletionSetsCount(entry.secondarySets))
                return "\(name) \(sets)"
            }.joined(separator: ", ")
            parts.append("\(locale.string(.uiSecondary)): \(details)")
        }
        return parts.joined(separator: ". ")
    }

    private var freshnessDiagramDescription: String {
        var parts = [locale.string(.uiMuscleGroupsFrontAndBackViews)]
        guard freshnessSummary.hasTrainedMuscles else {
            parts.append(locale.string(.uiMuscleFreshnessEmpty))
            return parts.joined(separator: ". ")
        }
        let groups: [(MuscleFreshnessStatus, [MuscleFreshnessEntry])] = [
            (.fatigued, freshnessSummary.fatiguedEntries),
            (.recovering, freshnessSummary.recoveringEntries),
            (.ready, freshnessSummary.readyEntries),
        ]
        for (status, entries) in groups where !entries.isEmpty {
            let details = entries.map { entry in
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                if let hours = entry.hoursSincePrimary {
                    return "\(name) \(LogMuscleFreshnessRow.elapsedText(hours: hours, locale: locale))"
                }
                return name
            }.joined(separator: ", ")
            parts.append("\(LogMuscleFreshnessRow.statusText(for: status, locale: locale)): \(details)")
        }
        return parts.joined(separator: ". ")
    }
}
