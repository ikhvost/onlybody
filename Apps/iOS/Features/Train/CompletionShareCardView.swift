import SwiftUI

struct CompletionShareCardView: View {
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let elapsedString: String
    let weightUnit: WeightUnit
    let productBrand: ProductBrand
    let productDisplayName: String
    let style: CompletionShareStyle

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space14) {
            HStack(spacing: Theme.space8) {
                ProductBrandMarkView(brand: productBrand, size: Theme.type28)
                Text(productDisplayName)
                    .font(Theme.fontSans(Theme.typeMeta, .bold))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(summary.finishedAt.formatted(.dateTime.month(.abbreviated).day().year().locale(locale)))
                    .font(Theme.fontMono(Theme.type12))
                    .foregroundStyle(Theme.text3)
            }

            VStack(alignment: .leading, spacing: Theme.space4) {
                Text(summary.workoutName.isEmpty ? locale.string(.uiMySession) : summary.workoutName)
                    .font(Theme.fontSans(Theme.type20, .bold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)

                Text(elapsedString)
                    .font(Theme.fontMono(Theme.type38, .medium))
                    .foregroundStyle(Theme.accent)
            }

            let isHoldOnly = summary.totalReps == 0 && summary.totalHoldSeconds > 0
            HStack(spacing: Theme.space8) {
                CompletionShareStatPill(
                    label: locale.string(.uiSets),
                    value: "\(summary.completedSets)/\(max(summary.plannedSets, summary.completedSets))"
                )
                CompletionShareStatPill(
                    label: locale.string(isHoldOnly ? .uiHold : .uiReps),
                    value: isHoldOnly
                        ? locale.string(.uiSecondsCount(summary.totalHoldSeconds))
                        : summary.totalReps.formatted(.number.locale(locale))
                )
                if summary.hasWeightedSets && summary.totalVolumeKg > 0 {
                    CompletionShareStatPill(
                        label: locale.string(.uiCompletionVolume),
                        value: weightUnit.formatted(kilograms: summary.totalVolumeKg, locale: locale)
                    )
                } else {
                    CompletionShareStatPill(
                        label: locale.string(.uiDesignStreak),
                        value: locale.string(.uiCompletionWeeksCount(summary.streakStats.current))
                    )
                }
            }

            Spacer(minLength: Theme.space4)

            CompletionShareStyleContent(
                summary: summary,
                weightUnit: weightUnit,
                style: style
            )

            Spacer(minLength: Theme.space0)
        }
        .padding(Theme.horizontalPadding)
        .frame(width: Theme.completionShareCardWidth, height: Theme.completionShareCardHeight)
        .background(Theme.bg)
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .strokeBorder(Theme.accent.opacity(0.3), lineWidth: 1)
        }
        .clipShape(.rect(cornerRadius: Theme.cornerRadius))
    }
}
