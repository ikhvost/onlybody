import SwiftUI

struct LogMuscleFreshnessList: View {
    private static let collapsedLimit = 6

    @Environment(\.locale) private var locale
    let summary: MuscleFreshnessSummary
    let selectedMuscle: MuscleGroup?
    @Binding var showsAll: Bool
    let onSelectMuscle: (MuscleGroup) -> Void

    private var visibleTrainedEntries: [MuscleFreshnessEntry] {
        showsAll ? summary.trainedEntries : Array(summary.trainedEntries.prefix(Self.collapsedLimit))
    }

    private var canExpand: Bool {
        summary.trainedEntries.count > Self.collapsedLimit || !summary.untrainedEntries.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space4) {
            ForEach(visibleTrainedEntries) { entry in
                LogMuscleFreshnessRow(
                    entry: entry,
                    isSelected: selectedMuscle == entry.muscle,
                    onSelect: { onSelectMuscle(entry.muscle) }
                )
            }

            if showsAll && !summary.untrainedEntries.isEmpty {
                MonoLabel(
                    text: locale.string(.uiMuscleFreshnessStatusUntrained),
                    size: Theme.type12,
                    color: Theme.text3,
                    tracking: 0.6
                )
                .padding(.top, Theme.space8)
                .padding(.horizontal, Theme.space10)

                ForEach(summary.untrainedEntries) { entry in
                    LogMuscleFreshnessRow(
                        entry: entry,
                        isSelected: false,
                        onSelect: {}
                    )
                }
            }

            if canExpand {
                Button {
                    showsAll.toggle()
                } label: {
                    Text(showsAll ? .uiMuscleVolumeShowLess : .uiMuscleVolumeShowAll(summary.entries.count))
                        .font(Theme.fontMono(Theme.type12, .medium))
                        .foregroundStyle(Theme.accent)
                        .frame(maxWidth: .infinity, minHeight: Theme.touchSize)
                }
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityIdentifier("log.muscleVolume.toggleAll")
            }
        }
    }
}
