import SwiftUI

struct LogMusclePeriodPicker: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let selectedPeriod: MuscleVolumePeriod
    let onSelect: (MuscleVolumePeriod) -> Void

    var body: some View {
        HStack(spacing: Theme.space8) {
            ForEach(MuscleVolumePeriod.allCases) { period in
                let isSelected = selectedPeriod == period
                Button {
                    onSelect(period)
                } label: {
                    HStack(spacing: Theme.space4) {
                        if isSelected && differentiateWithoutColor {
                            CheckIcon(color: Theme.accentDark, size: Theme.type11)
                                .accessibilityHidden(true)
                        }
                        Text(periodTitle(period))
                            .font(Theme.fontMono(Theme.type12, isSelected ? .bold : .regular))
                            .foregroundStyle(isSelected ? Theme.accentDark : Theme.text2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: Theme.touchSize)
                    .padding(.horizontal, Theme.space10)
                    .background(
                        isSelected ? Theme.accent : Theme.surface2,
                        in: .rect(cornerRadius: Theme.chipCornerRadius)
                    )
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityIdentifier("log.muscleVolume.period.\(period.days)")
            }
        }
    }

    private func periodTitle(_ period: MuscleVolumePeriod) -> String {
        switch period {
        case .week: locale.string(.uiMuscleVolumePeriod7Days)
        case .month: locale.string(.uiMuscleVolumePeriod30Days)
        }
    }
}
