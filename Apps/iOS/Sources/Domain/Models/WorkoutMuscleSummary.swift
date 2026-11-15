/// Derived workout information; never persisted.
nonisolated struct WorkoutMuscleSummary: Equatable, Sendable {
    let ranked: [WorkoutMuscleCount]
    let secondary: [String]
    let missingExercises: Int
    let totalSets: Int

    var focus: [String] { ranked.filter { $0.sets == ranked.first?.sets }.map(\.muscle) }
    /// Gold means at least half the largest primary-set count, rounded up for odd totals.
    var higherVolume: [String] {
        guard let maximum = ranked.first?.sets, maximum > 0 else { return [] }
        let threshold = maximum / 2 + maximum % 2
        return ranked.filter { $0.sets >= threshold }.map(\.muscle)
    }

    var lowerVolume: [String] {
        let higher = Set(higherVolume)
        return ranked.map(\.muscle).filter { !higher.contains($0) } + secondary
    }

    var diagram: MuscleDiagram { MuscleDiagram(primaryMuscles: higherVolume, secondaryMuscles: lowerVolume) }
}
