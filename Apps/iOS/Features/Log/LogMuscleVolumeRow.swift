import SwiftUI

struct LogMuscleVolumeRow: View {
    @Environment(\.locale) private var locale
    let entry: MuscleVolumeEntry
    let maxPrimarySets: Int
    let isSelected: Bool
    let onSelect: () -> Void

    private var progress: Double {
        guard maxPrimarySets > 0 else { return 0 }
        return min(max(Double(entry.primarySets) / Double(maxPrimarySets), 0), 1)
    }

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: Theme.space6) {
                HStack(spacing: Theme.space8) {
                    Circle()
                        .fill(MuscleAnatomyView.color(for: entry.intensity) ?? Theme.accent)
                        .frame(width: Theme.muscleLegendMarkerSize, height: Theme.muscleLegendMarkerSize)
                        .accessibilityHidden(true)

                    Text(CatalogLocalization.label(entry.muscle.rawValue, locale: locale))
                        .font(Theme.fontSans(Theme.typeMeta, isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? Theme.accent : Theme.text)
                        .lineLimit(1)

                    Spacer(minLength: Theme.space8)

                    Text(.uiCompletionSetsCount(entry.primarySets))
                        .font(Theme.fontMono(Theme.typeMeta, .semibold))
                        .foregroundStyle(isSelected ? Theme.accent : Theme.text2)
                }

                Capsule()
                    .fill(Theme.surface2)
                    .frame(height: Theme.completionProgressHeight)
                    .overlay {
                        Capsule()
                            .fill(MuscleAnatomyView.color(for: entry.intensity) ?? Theme.accent)
                            .scaleEffect(x: progress, y: 1, anchor: .leading)
                    }
                    .clipShape(.capsule)
                    .accessibilityHidden(true)

                if isSelected && entry.secondarySets > 0 {
                    Text(.uiMuscleVolumeSecondarySets(entry.secondarySets))
                        .font(Theme.fontMono(Theme.type12))
                        .foregroundStyle(Theme.text3)
                }
            }
            .padding(.horizontal, Theme.space10)
            .padding(.vertical, Theme.space8)
            .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
            .background(
                isSelected ? Theme.accentDim : Color.clear,
                in: .rect(cornerRadius: Theme.chipCornerRadius)
            )
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: Theme.chipCornerRadius)
                        .strokeBorder(Theme.accent, lineWidth: Theme.dividerThickness)
                }
            }
        }
        .buttonStyle(PressableButtonStyle(animates: false))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("log.muscleVolume.row.\(entry.muscle.rawValue)")
    }
}
