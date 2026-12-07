import Foundation

/// Computes personal records and chronological trend points from exercise history entries.
nonisolated struct ExerciseProgressCalculator: Sendable {
    func calculate(entries: [ExerciseHistoryEntry], isTimed: Bool = false) -> ExerciseProgressSummary {
        guard !entries.isEmpty else {
            return ExerciseProgressSummary(
                points: [],
                bestWeightKg: 0,
                bestEstimatedOneRepMaxKg: 0,
                bestSetReps: 0,
                bestTotalReps: 0,
                hasWeightedHistory: false,
                isTimed: isTimed
            )
        }

        let chronological = entries.sorted {
            if $0.date != $1.date { return $0.date < $1.date }
            return $0.id.uuidString < $1.id.uuidString
        }

        let points = chronological.map { makePoint(from: $0, isTimed: isTimed) }
        let bestWeightKg = points.map(\.maxWeightKg).max() ?? 0
        let bestEstimatedOneRepMaxKg = points.map(\.estimatedOneRepMaxKg).max() ?? 0
        let bestSetReps = points.map(\.maxSetReps).max() ?? 0
        let bestTotalReps = points.map(\.totalReps).max() ?? 0
        let hasWeightedHistory = points.contains { $0.maxWeightKg > 0 }

        return ExerciseProgressSummary(
            points: points,
            bestWeightKg: bestWeightKg,
            bestEstimatedOneRepMaxKg: bestEstimatedOneRepMaxKg,
            bestSetReps: bestSetReps,
            bestTotalReps: bestTotalReps,
            hasWeightedHistory: hasWeightedHistory,
            isTimed: isTimed
        )
    }

    private func makePoint(from entry: ExerciseHistoryEntry, isTimed: Bool) -> ExerciseProgressPoint {
        var maxWeightKg = 0.0
        var estimatedOneRepMaxKg = 0.0
        var maxSetReps = 0

        for item in entry.items {
            for index in item.setReps.indices {
                let reps = item.setReps[index]
                let weightKg = item.weightForSet(at: index) ?? item.weightKg ?? 0
                if reps > maxSetReps { maxSetReps = reps }
                if weightKg > maxWeightKg { maxWeightKg = weightKg }
                if !isTimed && weightKg > 0 && reps > 0 {
                    let oneRepMax = reps == 1 ? weightKg : weightKg * (1 + Double(reps) / 30.0)
                    if oneRepMax > estimatedOneRepMaxKg { estimatedOneRepMaxKg = oneRepMax }
                }
            }
        }

        return ExerciseProgressPoint(
            id: entry.id,
            date: entry.date,
            maxWeightKg: maxWeightKg,
            estimatedOneRepMaxKg: estimatedOneRepMaxKg,
            maxSetReps: maxSetReps,
            totalReps: entry.totalReps
        )
    }
}
