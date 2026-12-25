import SwiftUI

struct LogMuscleModePicker: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let selectedMode: LogMuscleDisplayMode
    let onSelect: (LogMuscleDisplayMode) -> Void

    var body: some View {
        HStack(spacing: Theme.space8) {
            ForEach(LogMuscleDisplayMode.allCases) { mode in
                let isSelected = selectedMode == mode
                Button {
                    onSelect(mode)
                } label: {
                    HStack(spacing: Theme.space4) {
                        if isSelected && differentiateWithoutColor {
                            CheckIcon(color: Theme.accentDark, size: Theme.type11)
                                .accessibilityHidden(true)
                        }
                        Text(modeTitle(mode))
                            .font(Theme.fontMono(Theme.type12, isSelected ? .bold : .regular))
                            .foregroundStyle(isSelected ? Theme.accentDark : Theme.text2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: Theme.touchSize)
                    .padding(.horizontal, Theme.space8)
                    .background(
                        isSelected ? Theme.accent : Theme.surface2,
                        in: .rect(cornerRadius: Theme.chipCornerRadius)
                    )
                }
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityIdentifier(accessibilityID(mode))
            }
        }
    }

    private func modeTitle(_ mode: LogMuscleDisplayMode) -> String {
        switch mode {
        case .volumeWeek: locale.string(.uiMuscleVolumePeriod7Days)
        case .volumeMonth: locale.string(.uiMuscleVolumePeriod30Days)
        case .freshness: locale.string(.uiMuscleFreshnessMode)
        }
    }

    private func accessibilityID(_ mode: LogMuscleDisplayMode) -> String {
        switch mode {
        case .volumeWeek: "log.muscleVolume.period.7"
        case .volumeMonth: "log.muscleVolume.period.30"
        case .freshness: "log.muscleVolume.mode.freshness"
        }
    }
}
