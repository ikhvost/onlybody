import SwiftUI

struct LogMuscleBreakdownList: View {
    private static let collapsedLimit = 6

    let entries: [MuscleVolumeEntry]
    let maxPrimarySets: Int
    let selectedMuscle: MuscleGroup?
    @Binding var showsAll: Bool
    let onSelectMuscle: (MuscleGroup) -> Void

    private var visibleEntries: [MuscleVolumeEntry] {
        showsAll ? entries : Array(entries.prefix(Self.collapsedLimit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space4) {
            ForEach(visibleEntries) { entry in
                LogMuscleVolumeRow(
                    entry: entry,
                    maxPrimarySets: maxPrimarySets,
                    isSelected: selectedMuscle == entry.muscle,
                    onSelect: { onSelectMuscle(entry.muscle) }
                )
            }

            if entries.count > Self.collapsedLimit {
                Button {
                    showsAll.toggle()
                } label: {
                    Text(showsAll ? .uiMuscleVolumeShowLess : .uiMuscleVolumeShowAll(entries.count))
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
