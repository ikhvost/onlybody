import SwiftUI

struct CompletionMetricsGrid: View {
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let weightUnit: WeightUnit

    var body: some View {
        let planned = max(summary.plannedSets, summary.completedSets)
        let progress = planned > 0 ? Double(summary.completedSets) / Double(planned) : 1
        let setsValue = summary.completedSets.formatted(.number.locale(locale))
        let isHoldOnly = summary.totalReps == 0 && summary.totalHoldSeconds > 0
        let workLabel = locale.string(isHoldOnly ? .uiHold : .uiReps)
        let workValue = isHoldOnly
            ? locale.string(.uiSecondsCount(summary.totalHoldSeconds))
            : summary.totalReps.formatted(.number.locale(locale))
        let streakValue = locale.string(.uiCompletionWeeksCount(summary.streakStats.current))
        let weekProgress = Double(min(summary.streakStats.currentWeekCompleted, summary.streakStats.weeklyGoal))
            / Double(max(1, summary.streakStats.weeklyGoal))

        if summary.hasWeightedSets && summary.totalVolumeKg > 0 {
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
                    label: workLabel,
                    value: workValue,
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
                    progress: weekProgress,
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
                    label: workLabel,
                    value: workValue,
                    isAccent: true
                )
                CompletionMetricCard(
                    label: locale.string(.uiDesignStreak),
                    value: streakValue,
                    progress: weekProgress,
                    isAccent: summary.streakStats.current > 0
                )
            }
        }
    }
}
