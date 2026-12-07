import SwiftUI

struct CompletionExerciseCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    let item: WorkoutCompletionExerciseItem
    let weightUnit: WeightUnit
    let isExpanded: Bool
    let onToggle: () -> Void
    let onHistory: ((String) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space0) {
            Button(action: onToggle) {
                HStack(spacing: Theme.space12) {
                    VStack(alignment: .leading, spacing: Theme.space4) {
                        HStack(spacing: Theme.space8) {
                            Text(CatalogLocalization.exercise(item.exerciseName, locale: locale))
                                .font(Theme.fontSans(Theme.typeBody, .bold))
                                .foregroundStyle(Theme.text)
                                .multilineTextAlignment(.leading)

                            if !item.records.isEmpty {
                                Text(.uiCompletionPRBadge)
                                    .font(Theme.fontMono(Theme.type11, .bold))
                                    .foregroundStyle(Theme.accentDark)
                                    .padding(.horizontal, Theme.space6)
                                    .padding(.vertical, Theme.space2)
                                    .background(Theme.accent, in: .rect(cornerRadius: Theme.completionBadgeCornerRadius))
                            }
                        }

                        HStack(spacing: Theme.space8) {
                            Text(summaryText)
                                .font(Theme.fontMono(Theme.type13))
                                .foregroundStyle(Theme.text2)

                            if let deltaText {
                                Text(deltaText)
                                    .font(Theme.fontMono(Theme.type12, .medium))
                                    .foregroundStyle(isPositiveDelta ? Theme.accent : Theme.text3)
                            }
                        }
                    }

                    Spacer(minLength: Theme.space8)

                    ChevronIcon(color: Theme.text2, size: Theme.type16)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isExpanded)
                        .accessibilityHidden(true)
                }
                .padding(Theme.cardInset)
                .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(PressableButtonStyle(animates: false))
            .accessibilityValue(locale.string(isExpanded ? .uiExpanded : .uiCollapsed))
            .accessibilityIdentifier("completion.exercise.\(item.order)")

            if isExpanded {
                VStack(alignment: .leading, spacing: Theme.space8) {
                    Rectangle()
                        .fill(Theme.border)
                        .frame(height: Theme.dividerThickness)

                    ForEach(item.setReps.indices, id: \.self) { index in
                        HStack(spacing: Theme.space12) {
                            MonoLabel(
                                text: locale.string(item.isTimed
                                    ? .uiSetSeconds(index + 1, item.setReps[index])
                                    : .uiSetReps(index + 1, item.setReps[index])),
                                size: Theme.type13,
                                color: Theme.text2,
                                tracking: 0.3
                            )
                            Spacer()
                            let weightKg = item.setWeightsKg.indices.contains(index) ? item.setWeightsKg[index] : 0
                            if weightKg > 0 {
                                Text(weightUnit.formatted(kilograms: weightKg, locale: locale))
                                    .font(Theme.fontMono(Theme.type13, .medium))
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }

                    if let onHistory, !item.exerciseName.isEmpty {
                        Button {
                            onHistory(item.exerciseName)
                        } label: {
                            Text(.uiCompletionViewHistory)
                                .font(Theme.fontSans(Theme.type13, .semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(minHeight: Theme.touchSize, alignment: .leading)
                        }
                        .buttonStyle(PressableButtonStyle(animates: false))
                    }
                }
                .padding(.horizontal, Theme.cardInset)
                .padding(.bottom, Theme.cardInset)
            }
        }
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .strokeBorder(Theme.border, lineWidth: 1)
        }
    }

    private var summaryText: String {
        let setsPart = locale.string(.uiCompletionSetsCount(item.setReps.count))
        let workPart = locale.string(item.isTimed ? .uiTotalSeconds(item.totalReps) : .uiTotalReps(item.totalReps))
        if item.totalVolumeKg > 0 {
            return "\(setsPart) · \(workPart) · \(weightUnit.formatted(kilograms: item.totalVolumeKg, locale: locale))"
        }
        return "\(setsPart) · \(workPart)"
    }

    private var isPositiveDelta: Bool {
        guard let delta = item.delta else { return false }
        if let weightDelta = delta.maxWeightKgDelta, abs(weightDelta) > 0.05 {
            return weightDelta > 0
        }
        return delta.repsDelta > 0
    }

    private var deltaText: String? {
        guard let delta = item.delta else { return nil }
        if let weightDelta = delta.maxWeightKgDelta, abs(weightDelta) > 0.05 {
            let value = weightUnit.value(fromKilograms: abs(weightDelta))
                .formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(locale))
            let sign = weightDelta > 0 ? "+" : "-"
            return "\(sign)\(value) \(weightUnit.rawValue)"
        }
        guard delta.repsDelta != 0 else { return nil }
        let sign = delta.repsDelta > 0 ? "+" : ""
        let unitLabel = locale.string(item.isTimed ? .uiSec : .uiReps)
        return "\(sign)\(delta.repsDelta) \(unitLabel)"
    }
}
