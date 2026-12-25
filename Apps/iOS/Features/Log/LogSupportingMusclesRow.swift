import SwiftUI

struct LogSupportingMusclesRow: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let entries: [MuscleVolumeEntry]
    let selectedMuscle: MuscleGroup?
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space8) {
            MonoLabel(text: locale.string(.uiSecondary), size: Theme.type12, color: Theme.text3, tracking: 0.6)

            FlowLayout(spacing: Theme.space6) {
                ForEach(entries) { entry in
                    let isSelected = selectedMuscle == entry.muscle
                    Button {
                        onSelectMuscle(entry.muscle)
                    } label: {
                        HStack(spacing: Theme.space6) {
                            Group {
                                if differentiateWithoutColor {
                                    RoundedRectangle(cornerRadius: Theme.space2)
                                        .strokeBorder(Theme.muscleDiagramSecondary, lineWidth: Theme.space2)
                                } else {
                                    Circle()
                                        .fill(Theme.muscleDiagramSecondary)
                                }
                            }
                            .frame(width: Theme.muscleLegendMarkerSize, height: Theme.muscleLegendMarkerSize)
                            .accessibilityHidden(true)

                            Text("\(CatalogLocalization.label(entry.muscle.rawValue, locale: locale)) · \(entry.secondarySets)")
                                .font(Theme.fontMono(Theme.type12, isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? Theme.accent : Theme.text2)
                        }
                        .padding(.horizontal, Theme.space10)
                        .frame(minHeight: Theme.touchSize)
                        .background(
                            isSelected ? Theme.accentDim : Theme.surface2,
                            in: .rect(cornerRadius: Theme.chipCornerRadius)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: Theme.chipCornerRadius)
                                .strokeBorder(
                                    isSelected ? Theme.accent : Theme.border,
                                    lineWidth: Theme.dividerThickness
                                )
                        }
                    }
                    .buttonStyle(PressableButtonStyle(animates: false))
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("log.muscleVolume.supporting.\(entry.muscle.rawValue)")
                }
            }
        }
    }
}
