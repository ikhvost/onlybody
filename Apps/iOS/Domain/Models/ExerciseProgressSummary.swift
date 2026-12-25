import Foundation

/// Personal records and chronological trend points derived from exercise history.
nonisolated struct ExerciseProgressSummary: Sendable, Equatable {
    let points: [ExerciseProgressPoint]
    let bestWeightKg: Double
    let bestEstimatedOneRepMaxKg: Double
    let bestSetReps: Int
    let bestTotalReps: Int
    let hasWeightedHistory: Bool
    let isTimed: Bool

    static let empty = ExerciseProgressSummary(
        points: [],
        bestWeightKg: 0,
        bestEstimatedOneRepMaxKg: 0,
        bestSetReps: 0,
        bestTotalReps: 0,
        hasWeightedHistory: false,
        isTimed: false
    )

    var availableMetrics: [ExerciseProgressMetric] {
        if isTimed {
            return hasWeightedHistory ? [.maxWeight, .maxSetReps, .totalReps] : [.maxSetReps, .totalReps]
        }
        return hasWeightedHistory ? [.maxWeight, .estimatedOneRepMax] : [.maxSetReps, .totalReps]
    }

    var defaultMetric: ExerciseProgressMetric {
        hasWeightedHistory ? .maxWeight : .maxSetReps
    }

    var hasTrendChart: Bool {
        points.count >= 2
    }
}
