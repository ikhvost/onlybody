import SwiftUI

struct CompletionShareStyleContent: View {
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let weightUnit: WeightUnit
    let style: CompletionShareStyle

    var body: some View {
        switch style {
        case .muscles:
            VStack(spacing: Theme.space10) {
                MuscleAnatomyView(diagram: summary.muscleSummary.diagram, image: Image(.muscleAnatomy))
                    .frame(maxHeight: 165)

                let topMuscles = Array((summary.muscleSummary.higherVolume + summary.muscleSummary.lowerVolume).prefix(3))
                if !topMuscles.isEmpty {
                    HStack(spacing: Theme.space6) {
                        ForEach(topMuscles, id: \.self) { muscle in
                            Text(CatalogLocalization.label(muscle, locale: locale))
                                .font(Theme.fontSans(Theme.type12, .semibold))
                                .foregroundStyle(Theme.accent)
                                .padding(.horizontal, Theme.space10)
                                .padding(.vertical, Theme.space4)
                                .background(Theme.accentDim, in: .capsule)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(Theme.space12)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        case .stats:
            VStack(alignment: .leading, spacing: Theme.space8) {
                if !summary.records.isEmpty {
                    HStack(spacing: Theme.space6) {
                        TrophyIcon(color: Theme.accent, size: Theme.type15)
                        Text(.uiCompletionPersonalRecords)
                            .font(Theme.fontSans(Theme.type13, .bold))
                            .foregroundStyle(Theme.accent)
                    }
                }
                ForEach(Array(summary.exercises.prefix(4))) { item in
                    HStack(spacing: Theme.space8) {
                        Text(CatalogLocalization.exercise(item.exerciseName, locale: locale))
                            .font(Theme.fontSans(Theme.type13, .medium))
                            .foregroundStyle(Theme.text)
                            .lineLimit(1)
                        Spacer(minLength: Theme.space8)
                        let workSummary = item.isTimed
                            ? locale.string(.uiSecondsCount(item.totalReps))
                            : "\(item.totalReps)"
                        Text("\(item.setReps.count)× · \(workSummary)")
                            .font(Theme.fontMono(Theme.type13))
                            .foregroundStyle(Theme.text2)
                        if item.maxWeightKg > 0 {
                            Text(weightUnit.formatted(kilograms: item.maxWeightKg, locale: locale))
                                .font(Theme.fontMono(Theme.type13, .semibold))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(.vertical, Theme.space4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Theme.space14)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        }
    }
}
