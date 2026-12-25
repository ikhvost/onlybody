import SwiftUI

struct LogMuscleFreshnessChips: View {
    @Environment(\.locale) private var locale
    let entries: [MuscleFreshnessEntry]
    let selectedMuscle: MuscleGroup?
    let onSelectMuscle: (MuscleGroup) -> Void

    var body: some View {
        FlowLayout(spacing: Theme.space6) {
            ForEach(entries) { entry in
                let isSelected = selectedMuscle == entry.muscle
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                let elapsed = entry.hoursSincePrimary.map { Self.elapsedText(hours: $0, locale: locale) } ?? ""
                Button {
                    onSelectMuscle(entry.muscle)
                } label: {
                    HStack(spacing: Theme.space6) {
                        LogMuscleFreshnessMarker(status: entry.status)

                        Text(elapsed.isEmpty ? name : "\(name) · \(elapsed)")
                            .font(Theme.fontMono(Theme.type12, isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? Theme.accent : Theme.text2)
                            .lineLimit(1)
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
                .accessibilityLabel(
                    [name, Self.statusText(for: entry.status, locale: locale), elapsed]
                        .filter { !$0.isEmpty }
                        .joined(separator: ", ")
                )
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("log.muscleFreshness.chip.\(entry.muscle.rawValue)")
            }
        }
    }

    static func elapsedText(hours: Int, locale: Locale) -> String {
        if hours < 1 {
            return locale.string(.uiMuscleFreshnessJustNow)
        }
        if hours < MuscleFreshnessCalculator.recoveringThresholdHours {
            return locale.string(.uiMuscleFreshnessHoursShort(hours))
        }
        return locale.string(.uiMuscleFreshnessDaysShort(hours / 24))
    }

    static func statusText(for status: MuscleFreshnessStatus, locale: Locale) -> String {
        switch status {
        case .fatigued: locale.string(.uiMuscleFreshnessStatusFatigued)
        case .recovering: locale.string(.uiMuscleFreshnessStatusRecovering)
        case .ready: locale.string(.uiMuscleFreshnessStatusReady)
        case .untrained: ""
        }
    }
}
