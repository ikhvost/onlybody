import SwiftUI

struct LogMuscleFreshnessRow: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let entry: MuscleFreshnessEntry
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        if entry.status == .untrained {
            HStack(spacing: Theme.space8) {
                LogMuscleFreshnessMarker(status: .untrained)

                Text(CatalogLocalization.label(entry.muscle.rawValue, locale: locale))
                    .font(Theme.fontSans(Theme.typeMeta, .regular))
                    .foregroundStyle(Theme.text3)
                    .lineLimit(1)

                Spacer(minLength: Theme.space8)

                Text(.uiMuscleFreshnessStatusUntrained)
                    .font(Theme.fontMono(Theme.type12))
                    .foregroundStyle(Theme.text3)
            }
            .padding(.horizontal, Theme.space10)
            .padding(.vertical, Theme.space8)
            .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("log.muscleFreshness.row.\(entry.muscle.rawValue)")
        } else {
            Button(action: onSelect) {
                VStack(alignment: .leading, spacing: Theme.space6) {
                    HStack(spacing: Theme.space8) {
                        LogMuscleFreshnessMarker(status: entry.status)

                        Text(CatalogLocalization.label(entry.muscle.rawValue, locale: locale))
                            .font(Theme.fontSans(Theme.typeMeta, isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? Theme.accent : Theme.text)
                            .lineLimit(1)

                        Spacer(minLength: Theme.space8)

                        if let hours = entry.hoursSincePrimary {
                            Text(Self.elapsedText(hours: hours, locale: locale))
                                .font(Theme.fontMono(Theme.typeMeta, .semibold))
                                .foregroundStyle(isSelected ? Theme.accent : (MuscleAnatomyView.color(for: entry.status) ?? Theme.text2))
                        }
                    }

                    if differentiateWithoutColor || isSelected {
                        HStack(spacing: Theme.space6) {
                            Text(Self.statusText(for: entry.status, locale: locale))
                                .font(Theme.fontMono(Theme.type12, .medium))
                                .foregroundStyle(MuscleAnatomyView.color(for: entry.status) ?? Theme.text3)

                            if isSelected, let summary = selectedSummaryText {
                                Text("· \(summary)")
                                    .font(Theme.fontMono(Theme.type12))
                                    .foregroundStyle(Theme.text3)
                                    .lineLimit(1)
                            }
                        }
                    }

                    if isSelected && entry.hasMoreRecentSecondary, let secondaryHours = entry.hoursSinceSecondary {
                        Text(.uiMuscleFreshnessSecondaryRecent(Self.elapsedText(hours: secondaryHours, locale: locale)))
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
            .accessibilityIdentifier("log.muscleFreshness.row.\(entry.muscle.rawValue)")
        }
    }

    private var selectedSummaryText: String? {
        guard entry.lastPrimarySets > 0 else { return nil }
        let setsText = locale.string(.uiCompletionSetsCount(entry.lastPrimarySets))
        if let workoutName = entry.lastPrimaryWorkoutName, !workoutName.isEmpty {
            return "\(workoutName) · \(setsText)"
        }
        return setsText
    }

    static func elapsedText(hours: Int, locale: Locale) -> String {
        if hours < 1 {
            return locale.string(.uiMuscleFreshnessJustNow)
        }
        if hours < MuscleFreshnessCalculator.recoveringThresholdHours {
            return locale.string(.uiMuscleFreshnessHoursAgo(hours))
        }
        return locale.string(.uiMuscleFreshnessDaysAgo(hours / 24))
    }

    static func statusText(for status: MuscleFreshnessStatus, locale: Locale) -> String {
        switch status {
        case .fatigued: locale.string(.uiMuscleFreshnessStatusFatigued)
        case .recovering: locale.string(.uiMuscleFreshnessStatusRecovering)
        case .ready: locale.string(.uiMuscleFreshnessStatusReady)
        case .untrained: locale.string(.uiMuscleFreshnessStatusUntrained)
        }
    }
}
