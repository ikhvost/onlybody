import SwiftUI

struct LogMuscleHeatmapLegend: View {
    @Environment(\.locale) private var locale
    let hasSupportingOnly: Bool

    var body: some View {
        FlowLayout(spacing: Theme.space12) {
            HStack(spacing: Theme.space6) {
                Text(.uiMuscleVolumeLess)
                    .font(Theme.fontSans(Theme.type12))
                    .foregroundStyle(Theme.text3)

                HStack(spacing: Theme.space3) {
                    ForEach([Theme.muscleHeatmapLow, Theme.muscleHeatmapMedium, Theme.accent], id: \.self) { color in
                        Rectangle()
                            .fill(color)
                            .frame(width: Theme.muscleLegendMarkerSize, height: Theme.muscleLegendMarkerSize)
                            .clipShape(.rect(cornerRadius: Theme.space2))
                    }
                }

                Text(.uiMuscleVolumeMore)
                    .font(Theme.fontSans(Theme.type12))
                    .foregroundStyle(Theme.text3)
            }
            .accessibilityElement(children: .combine)

            if hasSupportingOnly {
                MuscleDiagramLegendItem(
                    title: locale.string(.uiSecondary),
                    color: Theme.muscleDiagramSecondary,
                    isSecondary: true
                )
            }
        }
    }
}
