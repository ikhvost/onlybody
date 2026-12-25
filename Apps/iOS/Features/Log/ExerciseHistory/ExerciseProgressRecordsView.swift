import SwiftUI

struct ExerciseProgressRecordsView: View {
    @Environment(\.locale) private var locale
    let summary: ExerciseProgressSummary
    let formattedWeight: (Double) -> String

    var body: some View {
        HStack(spacing: Theme.space10) {
            if summary.isTimed {
                if summary.hasWeightedHistory {
                    ExerciseProgressRecordCard(
                        label: locale.string(.uiCompletionRecordMaxWeight),
                        value: formattedWeight(summary.bestWeightKg)
                    )
                    ExerciseProgressRecordCard(
                        label: locale.string(.uiProgressBestSet),
                        value: "\(summary.bestSetReps)",
                        detail: locale.string(.uiSec)
                    )
                } else {
                    ExerciseProgressRecordCard(
                        label: locale.string(.uiProgressBestSet),
                        value: "\(summary.bestSetReps)",
                        detail: locale.string(.uiSec)
                    )
                    ExerciseProgressRecordCard(
                        label: locale.string(.uiProgressBestSession),
                        value: "\(summary.bestTotalReps)",
                        detail: locale.string(.uiSec)
                    )
                }
            } else if summary.hasWeightedHistory {
                ExerciseProgressRecordCard(
                    label: locale.string(.uiCompletionRecordMaxWeight),
                    value: formattedWeight(summary.bestWeightKg)
                )
                ExerciseProgressRecordCard(
                    label: locale.string(.uiProgressEstimatedOneRepMax),
                    value: formattedWeight(summary.bestEstimatedOneRepMaxKg)
                )
            } else {
                ExerciseProgressRecordCard(
                    label: locale.string(.uiProgressBestSet),
                    value: "\(summary.bestSetReps)",
                    detail: locale.string(.uiReps)
                )
                ExerciseProgressRecordCard(
                    label: locale.string(.uiProgressBestSession),
                    value: "\(summary.bestTotalReps)",
                    detail: locale.string(.uiReps)
                )
            }
        }
        .accessibilityIdentifier("exerciseHistory.records")
    }
}
