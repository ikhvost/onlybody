import SwiftUI

struct CompletionMetricsGrid: View {
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let weightUnit: WeightUnit

    var body: some View {
        let planned = max(summary.plannedSets, summary.completedSets)
        let progress = planned > 0 ? Double(summary.completedSets) / Double(planned) : 1
        let setsValue = summary.completedSets.formatted(.number.locale(locale))
        let repsValue = summary.totalReps.formatted(.number.locale(locale))
        let streakValue = locale.string(.uiCompletionDaysCount(summary.streakStats.current))

        if summary.hasWeightedSets {
            let volumeValue = weightUnit.value(fromKilograms: summary.totalVolumeKg)
                .formatted(.number.precision(.fractionLength(0...1)).locale(locale))
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: Theme.space8),
                    GridItem(.flexible(), spacing: Theme.space8),
                ],
                spacing: Theme.space8
            ) {
                CompletionMetricCard(
                    label: locale.string(.uiSets),
                    value: setsValue,
                    detail: planned > 0 ? "/\(planned)" : nil,
                    progress: progress,
                    valueIdentifier: "completion.sets"
                )
                CompletionMetricCard(
                    label: locale.string(.uiReps),
                    value: repsValue,
                    isAccent: true
                )
                CompletionMetricCard(
                    label: locale.string(.uiCompletionVolume),
                    value: volumeValue,
                    detail: weightUnit.rawValue,
                    isAccent: true
                )
                CompletionMetricCard(
                    label: locale.string(.uiDesignStreak),
                    value: streakValue,
                    isAccent: summary.streakStats.current > 0
                )
            }
        } else {
            HStack(spacing: Theme.space8) {
                CompletionMetricCard(
                    label: locale.string(.uiSets),
                    value: setsValue,
                    detail: planned > 0 ? "/\(planned)" : nil,
                    progress: progress,
                    valueIdentifier: "completion.sets"
                )
                CompletionMetricCard(
                    label: locale.string(.uiReps),
                    value: repsValue,
                    isAccent: true
                )
                CompletionMetricCard(
                    label: locale.string(.uiDesignStreak),
                    value: streakValue,
                    isAccent: summary.streakStats.current > 0
                )
            }
        }
    }
}
