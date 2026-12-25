import SwiftUI

struct LogMuscleFreshnessChips: View {
    private static let daysThresholdHours = 48

    @Environment(\.locale) private var locale
    let entries: [MuscleFreshnessEntry]

    var body: some View {
        FlowLayout(spacing: Theme.space6) {
            ForEach(entries) { entry in
                let name = CatalogLocalization.label(entry.muscle.rawValue, locale: locale)
                let elapsed = entry.hoursSincePrimary.map { Self.elapsedText(hours: $0, locale: locale) } ?? ""
                HStack(spacing: Theme.space6) {
                    LogMuscleFreshnessMarker(status: entry.status)

                    Text(elapsed.isEmpty ? name : "\(name) · \(elapsed)")
                        .font(Theme.fontMono(Theme.type12, .regular))
                        .foregroundStyle(Theme.text2)
                        .lineLimit(1)
                }
                .padding(.horizontal, Theme.space10)
                .padding(.vertical, Theme.space8)
                .background(Theme.surface2, in: .rect(cornerRadius: Theme.chipCornerRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.chipCornerRadius)
                        .strokeBorder(Theme.border, lineWidth: Theme.dividerThickness)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    [name, Self.statusText(for: entry.status, locale: locale), elapsed]
                        .filter { !$0.isEmpty }
                        .joined(separator: ", ")
                )
                .accessibilityIdentifier("log.muscleFreshness.chip.\(entry.muscle.rawValue)")
            }
        }
    }

    static func elapsedText(hours: Int, locale: Locale) -> String {
        if hours < 1 {
            return locale.string(.uiMuscleFreshnessJustNow)
        }
        if hours < daysThresholdHours {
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
