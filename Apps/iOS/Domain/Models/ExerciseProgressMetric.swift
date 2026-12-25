import Foundation

/// Selectable metrics plotted in the exercise progress chart.
nonisolated enum ExerciseProgressMetric: String, CaseIterable, Sendable, Hashable {
    case maxWeight
    case estimatedOneRepMax
    case maxSetReps
    case totalReps

    var isWeightMetric: Bool {
        self == .maxWeight || self == .estimatedOneRepMax
    }
}
