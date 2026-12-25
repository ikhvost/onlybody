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
                .accessibilityIdentifier(accessibilityID(mode))
            }
        }
    }

    private func modeTitle(_ mode: LogMuscleDisplayMode) -> String {
        switch mode {
        case .volume: locale.string(.uiMuscleVolumeModeWeek)
        case .freshness: locale.string(.uiMuscleFreshnessMode)
        }
    }

    private func accessibilityID(_ mode: LogMuscleDisplayMode) -> String {
        switch mode {
        case .volume: "log.muscleVolume.mode.volume"
        case .freshness: "log.muscleVolume.mode.freshness"
        }
    }
}
