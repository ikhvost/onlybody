import Foundation

/// One chronological session measurement for an exercise trend chart.
nonisolated struct ExerciseProgressPoint: Identifiable, Sendable, Equatable {
    let id: UUID
    let date: Date
    let maxWeightKg: Double
    let estimatedOneRepMaxKg: Double
    let maxSetReps: Int
    let totalReps: Int

    func value(for metric: ExerciseProgressMetric) -> Double {
        switch metric {
        case .maxWeight: maxWeightKg
        case .estimatedOneRepMax: estimatedOneRepMaxKg
        case .maxSetReps: Double(maxSetReps)
        case .totalReps: Double(totalReps)
        }
    }
}
