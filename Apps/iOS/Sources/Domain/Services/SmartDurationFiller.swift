import Foundation

/// Multiple-choice knapsack: retain coverage, vary sets, and use at most one exercise per family.
nonisolated struct SmartDurationFiller: Sendable {
    func fill(required: [GeneratedMovement], candidates: [ExerciseSnapshot],
              configuration: SmartWorkoutConfiguration, fixedNames: Set<String> = []) -> [GeneratedMovement] {
        let prescription = SmartPrescription()
        let duration = SmartDurationPolicy()
        let budget = duration.maximumSeconds(minutes: configuration.durationMinutes)
        let limit = duration.maximumExercises(minutes: configuration.durationMinutes)
        let grouped = Dictionary(grouping: candidates) { $0.smartMetadata?.family ?? "" }
        let ranks = Dictionary(uniqueKeysWithValues: candidates.enumerated().map { ($0.element.name, $0.offset) })
        let anchors = Dictionary(uniqueKeysWithValues: required.map { ($0.exercise.smartMetadata?.family ?? "", $0.exercise) })
        let families = grouped.keys.sorted {
            let first = anchors[$0] ?? grouped[$0]?.first
            let second = anchors[$1] ?? grouped[$1]?.first
            if first?.smartMetadata?.role != second?.smartMetadata?.role { return first?.smartMetadata?.role == .main }
            return (ranks[first?.name ?? ""] ?? 0) < (ranks[second?.name ?? ""] ?? 0)
        }
        let empty = SmartBudgetState()
        var states = [empty.key: empty]
        for family in families {
            let anchor = required.first { $0.exercise.smartMetadata?.family == family }
            let preferred = anchor?.exercise ?? grouped[family]?.first
            let muscles = SmartTargetPolicy().muscles(for: configuration.targetMuscleGroups)
            let needed = Set(anchor?.exercise.primaryMuscles ?? []).intersection(muscles)
            let exercises = (grouped[family] ?? []).filter { exercise in
                exercise.smartMetadata?.role == preferred?.smartMetadata?.role
                    && needed.isSubset(of: Set(exercise.primaryMuscles))
                    && (anchor == nil || !fixedNames.contains(anchor?.exercise.name ?? "") || exercise.name == anchor?.exercise.name)
            }
            let options = exercises.flatMap { exercise in
                prescription.setRange(for: exercise).map { sets in
                    var movement = prescription.movement(exercise)
                    movement.sets = sets
                    return movement
                }
            }
            var next: [SmartBudgetKey: SmartBudgetState] = anchor == nil ? states : [:]
            // Sorted traversal and an explicit tie-break keep equal-cost solutions reproducible.
            for key in states.keys.sorted() {
                guard let state = states[key], state.movements.count < limit else { continue }
                for movement in options {
                    let seconds = state.seconds + (state.movements.last?.restSeconds ?? 0)
                        + prescription.seconds(movement) - movement.restSeconds
                    guard seconds <= budget else { continue }
                    let candidate = SmartBudgetState(movements: state.movements + [movement], seconds: seconds,
                        preferenceCost: state.preferenceCost + 1_000 + (ranks[movement.exercise.name] ?? 0))
                    if let existing = next[candidate.key], existing.preferenceCost <= candidate.preferenceCost { continue }
                    next[candidate.key] = candidate
                }
            }
            states = next
        }
        return best(in: states, configuration: configuration)?.movements ?? required
    }

    private func best(in states: [SmartBudgetKey: SmartBudgetState], configuration: SmartWorkoutConfiguration) -> SmartBudgetState? {
        let duration = SmartDurationPolicy()
        let choices = states.keys.sorted().compactMap { states[$0] }
        let complete = choices.filter {
            $0.seconds >= duration.minimumCompleteSeconds(minutes: configuration.durationMinutes)
                && SmartTargetPolicy().gaps(targets: configuration.targetMuscleGroups,
                                           exercises: $0.movements.map(\.exercise)).isEmpty
        }
        let target = duration.targetSeconds(minutes: configuration.durationMinutes)
        let ranked = complete.isEmpty ? choices.sorted {
            if $0.seconds != $1.seconds { return $0.seconds > $1.seconds }
            if $0.movements.count != $1.movements.count { return $0.movements.count < $1.movements.count }
            return $0.preferenceCost < $1.preferenceCost
        } : complete.sorted {
            if $0.movements.count != $1.movements.count { return $0.movements.count < $1.movements.count }
            let firstDistance = abs($0.seconds - target), secondDistance = abs($1.seconds - target)
            if firstDistance != secondDistance { return firstDistance < secondDistance }
            return $0.preferenceCost < $1.preferenceCost
        }
        return ranked.first
    }
}
