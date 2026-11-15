import Foundation

/// Searches a bounded set of alternatives without changing settings, anchors or storage.
nonisolated struct SmartWorkoutReroller: Sendable {
    func reroll(configuration: SmartWorkoutConfiguration, exercises: [ExerciseSnapshot],
                currentItems: [WorkoutItemSnapshot], seed: UInt64) -> SmartGenerationResult? {
        let previousNames = Set(currentItems.compactMap { $0.exercise?.name })
        let generator = SmartSelectionGenerator()
        var best: SmartGenerationResult?
        for attempt in 0..<8 {
            let context = SmartGenerationContext(previousExerciseNames: previousNames.sorted(),
                variationSeed: SmartPlanningClock().stableScore(String(attempt), seed: seed), variesMainExercises: true)
            let candidate = generator.plan(configuration: configuration, from: exercises, context: context)
            let names = Set(candidate.movements.map(\.exercise.name))
            guard candidate.status != .unavailable, !names.isEmpty, names != previousNames else { continue }
            if let existing = best {
                if isPreferred(candidate, over: existing, previousNames: previousNames, configuration: configuration) {
                    best = candidate
                }
            } else {
                best = candidate
            }
        }
        return best
    }

    private func isPreferred(_ candidate: SmartGenerationResult, over existing: SmartGenerationResult,
                             previousNames: Set<String>, configuration: SmartWorkoutConfiguration) -> Bool {
        if candidate.status != existing.status { return candidate.status == .complete }
        let candidateOverlap = previousNames.intersection(candidate.movements.map(\.exercise.name)).count
        let existingOverlap = previousNames.intersection(existing.movements.map(\.exercise.name)).count
        if candidateOverlap != existingOverlap { return candidateOverlap < existingOverlap }
        let target = SmartDurationPolicy().targetSeconds(minutes: configuration.durationMinutes)
        return abs(candidate.estimatedSeconds - target) < abs(existing.estimatedSeconds - target)
    }
}
