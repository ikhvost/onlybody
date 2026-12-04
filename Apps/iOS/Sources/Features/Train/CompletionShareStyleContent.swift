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
        case .activity:
            VStack(alignment: .leading, spacing: Theme.space12) {
                MonoLabel(
                    text: locale.string(.uiCompletionLast12Weeks),
                    size: Theme.type11,
                    color: Theme.text3,
                    tracking: 1.0
                )

                VStack(spacing: Theme.space3) {
                    ForEach(0..<summary.activityHeatmap.rows.count, id: \.self) { row in
                        HStack(spacing: Theme.space3) {
                            ForEach(0..<summary.activityHeatmap.rows[row].count, id: \.self) { col in
                                let day = summary.activityHeatmap.rows[row][col]
                                RoundedRectangle(cornerRadius: Theme.activityCellCornerRadius)
                                    .fill(day.isActive ? Theme.accent : (day.isFuture ? Theme.surface2.opacity(0.35) : Theme.surface2))
                                    .frame(height: Theme.space10)
                            }
                        }
                    }
                }

                HStack(spacing: Theme.space8) {
                    CompletionShareStatPill(label: locale.string(.uiDesignStreak), value: "\(summary.streakStats.current)")
                    CompletionShareStatPill(label: locale.string(.uiDesignBest), value: "\(summary.streakStats.longest)")
                    CompletionShareStatPill(label: locale.string(.uiDesignSessions), value: "\(summary.streakStats.total)")
                }
            }
            .padding(Theme.space14)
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
                        Text("\(item.setReps.count)× · \(item.totalReps)")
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
