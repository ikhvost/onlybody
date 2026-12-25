import Foundation

/// Multiple-choice knapsack: retain coverage, vary sets, balance roles/patterns, and use at most one exercise per family.
nonisolated struct SmartDurationFiller: Sendable {
    private struct PoolSummary {
        let families: [String]
        let grouped: [String: [ExerciseSnapshot]]
        let ranks: [String: Int]
        let representatives: [ExerciseSnapshot]
        let desiredMask: Int
        let hasMainCandidates: Bool
        let hasAccessoryCandidates: Bool
    }

    private struct SearchContext {
        let pool: PoolSummary
        let configuration: SmartWorkoutConfiguration
        let maxMainCap: Int
    }

    func fill(required: [GeneratedMovement], candidates: [ExerciseSnapshot],
              configuration: SmartWorkoutConfiguration, fixedNames: Set<String> = []) -> [GeneratedMovement] {
        let pool = buildPool(required: required, candidates: candidates, configuration: configuration, fixedNames: fixedNames)
        let maxMainCap = SmartDurationPolicy().preferredMaximumMainExercises(minutes: configuration.durationMinutes) + 1
        let context = SearchContext(pool: pool, configuration: configuration, maxMainCap: maxMainCap)
        let empty = SmartBudgetState()
        var states = [empty.key(maxMainCap: maxMainCap): empty]

        for family in pool.families {
            let anchor = required.first { $0.exercise.smartMetadata?.family == family }
            let options = familyOptions(family: family, anchor: anchor, pool: pool,
                                        configuration: configuration, fixedNames: fixedNames)
            guard !options.isEmpty else { continue }
            states = advance(states: states, options: options, anchor: anchor, context: context)
        }
        return best(in: states, configuration: configuration, pool: pool)?.movements ?? required
    }

    private func buildPool(required: [GeneratedMovement], candidates: [ExerciseSnapshot],
                           configuration: SmartWorkoutConfiguration, fixedNames: Set<String>) -> PoolSummary {
        let grouped = Dictionary(grouping: candidates) { $0.smartMetadata?.family ?? "" }
        let ranks = Dictionary(uniqueKeysWithValues: candidates.enumerated().map { ($0.element.name, $0.offset) })
        let anchors = Dictionary(uniqueKeysWithValues: required.map { ($0.exercise.smartMetadata?.family ?? "", $0.exercise) })
        let sortedFamilies = grouped.keys.sorted {
            let first = anchors[$0] ?? grouped[$0]?.first
            let second = anchors[$1] ?? grouped[$1]?.first
            if first?.smartMetadata?.role != second?.smartMetadata?.role { return first?.smartMetadata?.role == .main }
            return (ranks[first?.name ?? ""] ?? 0) < (ranks[second?.name ?? ""] ?? 0)
        }
        let families = cappedFamilies(sortedFamilies, grouped: grouped, anchors: anchors, ranks: ranks, targets: configuration.targetMuscleGroups)
        let representatives = families.compactMap { family -> ExerciseSnapshot? in
            let anchor = required.first { $0.exercise.smartMetadata?.family == family }
            return selectedExercise(family: family, anchor: anchor, grouped: grouped,
                                    configuration: configuration, fixedNames: fixedNames)
        }
        let desiredMask = SmartMovementPolicy().desiredPatternMask(targets: configuration.targetMuscleGroups, available: representatives)
        return PoolSummary(
            families: families, grouped: grouped, ranks: ranks, representatives: representatives, desiredMask: desiredMask,
            hasMainCandidates: representatives.contains { $0.smartMetadata?.role == .main },
            hasAccessoryCandidates: representatives.contains { $0.smartMetadata?.role == .accessory }
        )
    }

    private func cappedFamilies(_ sortedFamilies: [String], grouped: [String: [ExerciseSnapshot]],
                                anchors: [String: ExerciseSnapshot], ranks: [String: Int], targets: [String]) -> [String] {
        var extraMains = 0
        var extraAccessories = 0
        var extraCores = 0
        let allowsMultipleCores = targets.contains("Core")
        return sortedFamilies.filter { family in
            if anchors[family] != nil { return true }
            let role = grouped[family]?.first?.smartMetadata?.role
            if role == .main {
                guard extraMains < 8 else { return false }
                extraMains += 1
                return true
            }
            if grouped[family]?.first?.smartMetadata?.movement == .core && !allowsMultipleCores {
                guard extraCores < 2 else { return false }
                extraCores += 1
            }
            guard extraAccessories < 10 else { return false }
            extraAccessories += 1
            return true
        }.sorted {
            let first = anchors[$0] ?? grouped[$0]?.first
            let second = anchors[$1] ?? grouped[$1]?.first
            if first?.smartMetadata?.role != second?.smartMetadata?.role { return first?.smartMetadata?.role == .main }
            return (ranks[first?.name ?? ""] ?? 0) < (ranks[second?.name ?? ""] ?? 0)
        }
    }

    private func selectedExercise(family: String, anchor: GeneratedMovement?, grouped: [String: [ExerciseSnapshot]],
                                  configuration: SmartWorkoutConfiguration, fixedNames: Set<String>) -> ExerciseSnapshot? {
        let preferred = anchor?.exercise ?? grouped[family]?.first
        let muscles = SmartTargetPolicy().muscles(for: configuration.targetMuscleGroups)
        let needed = Set(anchor?.exercise.primaryMuscles ?? []).intersection(muscles)
        return (grouped[family] ?? []).first { exercise in
            exercise.smartMetadata?.role == preferred?.smartMetadata?.role
                && needed.isSubset(of: Set(exercise.primaryMuscles))
                && (anchor == nil || !fixedNames.contains(anchor?.exercise.name ?? "") || exercise.name == anchor?.exercise.name)
        }
    }

    private func familyOptions(family: String, anchor: GeneratedMovement?, pool: PoolSummary,
                               configuration: SmartWorkoutConfiguration, fixedNames: Set<String>) -> [GeneratedMovement] {
        guard let chosen = selectedExercise(family: family, anchor: anchor, grouped: pool.grouped,
                                            configuration: configuration, fixedNames: fixedNames) else { return [] }
        let prescription = SmartPrescription()
        return prescription.setRange(for: chosen).map { sets in
            var movement = prescription.movement(chosen)
            movement.sets = sets
            return movement
        }
    }

    private func advance(states: [SmartBudgetKey: SmartBudgetState], options: [GeneratedMovement],
                         anchor: GeneratedMovement?, context: SearchContext) -> [SmartBudgetKey: SmartBudgetState] {
        let prescription = SmartPrescription()
        let duration = SmartDurationPolicy()
        let policy = SmartMovementPolicy()
        let targets = context.configuration.targetMuscleGroups
        let budget = duration.maximumSeconds(minutes: context.configuration.durationMinutes)
        let limit = duration.maximumExercises(minutes: context.configuration.durationMinutes)
        let allowsMultipleCores = targets.contains("Core")
        var next: [SmartBudgetKey: SmartBudgetState] = anchor == nil ? states : [:]

        // Sorted traversal and an explicit tie-break keep equal-cost solutions reproducible.
        for key in states.keys.sorted() {
            guard let state = states[key], state.movements.count < limit else { continue }
            for movement in options {
                let seconds = state.seconds + (state.movements.last?.restSeconds ?? 0)
                    + prescription.seconds(movement) - movement.restSeconds
                guard seconds <= budget else { continue }
                let updatedMovements = state.movements + [movement]
                let offPenalty = policy.isOffTargetMovement(movement.exercise, targets: targets) ? 50_000 : 0
                let coreCount = state.movements.filter { $0.exercise.smartMetadata?.movement == .core }.count
                let extraCorePenalty = (!allowsMultipleCores && movement.exercise.smartMetadata?.movement == .core && coreCount >= 1) ? 10_000 : 0
                let cost = state.preferenceCost + 1_000 + (context.pool.ranks[movement.exercise.name] ?? 0) + offPenalty + extraCorePenalty
                let mainCount = state.mainCount + (movement.exercise.smartMetadata?.role == .main ? 1 : 0)
                let mask = policy.patternMask(for: updatedMovements, targets: targets, desiredMask: context.pool.desiredMask)
                let candidate = SmartBudgetState(movements: updatedMovements, seconds: seconds, preferenceCost: cost,
                                                 mainCount: mainCount, patternMask: mask)
                let candidateKey = candidate.key(maxMainCap: context.maxMainCap)
                if let existing = next[candidateKey], existing.preferenceCost <= candidate.preferenceCost { continue }
                next[candidateKey] = candidate
            }
        }
        return next
    }

    private func best(in states: [SmartBudgetKey: SmartBudgetState],
                      configuration: SmartWorkoutConfiguration, pool: PoolSummary) -> SmartBudgetState? {
        let duration = SmartDurationPolicy()
        let choices = states.keys.sorted().compactMap { states[$0] }
        let complete = choices.filter {
            $0.seconds >= duration.minimumCompleteSeconds(minutes: configuration.durationMinutes)
                && SmartTargetPolicy().gaps(targets: configuration.targetMuscleGroups,
                                           exercises: $0.movements.map(\.exercise)).isEmpty
        }
        if complete.isEmpty {
            return choices.sorted { precedesIncomplete($0, $1, configuration: configuration, desiredMask: pool.desiredMask) }.first
        }
        return complete.sorted { precedesComplete($0, $1, configuration: configuration, pool: pool) }.first
    }

    private struct CompleteScore: Comparable {
        let offTarget: Int
        let missingPatterns: Int
        let extraCore: Int
        let rolePenalty: Int
        let allUnilateralMains: Int
        let negativeDistinctMovements: Int
        let timeBucket: Int
        let preferenceCost: Int
        let timeDistance: Int
        let movementCount: Int

        static func < (lhs: Self, rhs: Self) -> Bool {
            let lhsPrimary = (lhs.offTarget, lhs.missingPatterns, lhs.extraCore, lhs.rolePenalty, lhs.allUnilateralMains)
            let rhsPrimary = (rhs.offTarget, rhs.missingPatterns, rhs.extraCore, rhs.rolePenalty, rhs.allUnilateralMains)
            if lhsPrimary != rhsPrimary { return lhsPrimary < rhsPrimary }
            let lhsSecondary = (lhs.negativeDistinctMovements, lhs.timeBucket, lhs.preferenceCost, lhs.timeDistance, lhs.movementCount)
            let rhsSecondary = (rhs.negativeDistinctMovements, rhs.timeBucket, rhs.preferenceCost, rhs.timeDistance, rhs.movementCount)
            return lhsSecondary < rhsSecondary
        }
    }

    private func precedesComplete(_ first: SmartBudgetState, _ second: SmartBudgetState,
                                  configuration: SmartWorkoutConfiguration, pool: PoolSummary) -> Bool {
        completeScore(first, configuration: configuration, pool: pool)
            < completeScore(second, configuration: configuration, pool: pool)
    }

    private func completeScore(_ state: SmartBudgetState, configuration: SmartWorkoutConfiguration,
                               pool: PoolSummary) -> CompleteScore {
        let policy = SmartMovementPolicy()
        let duration = SmartDurationPolicy()
        let targets = configuration.targetMuscleGroups
        let offTarget = state.movements.filter { policy.isOffTargetMovement($0.exercise, targets: targets) }.count
        let missingPatterns = (pool.desiredMask & ~state.patternMask).nonzeroBitCount
        let coreCount = state.movements.filter { $0.exercise.smartMetadata?.movement == .core }.count
        let extraCore = targets.contains("Core") ? 0 : max(0, coreCount - 1)
        let accessoryCount = state.movements.count - state.mainCount
        let noMain = (pool.hasMainCandidates && state.mainCount == 0) ? 10 : 0
        let overMain = pool.hasAccessoryCandidates
            ? max(0, state.mainCount - duration.preferredMaximumMainExercises(minutes: configuration.durationMinutes)) * 2 : 0
        let underAcc = pool.hasAccessoryCandidates
            ? max(0, duration.preferredMinimumAccessoryExercises(minutes: configuration.durationMinutes) - accessoryCount) : 0
        let unilateralMains = state.movements.filter {
            $0.exercise.smartMetadata?.role == .main && $0.exercise.smartMetadata?.repetitionRule != .total
        }.count
        let targetSeconds = duration.targetSeconds(minutes: configuration.durationMinutes)
        let distance = abs(state.seconds - targetSeconds)
        return CompleteScore(
            offTarget: offTarget,
            missingPatterns: missingPatterns,
            extraCore: extraCore,
            rolePenalty: noMain + overMain + underAcc,
            allUnilateralMains: (state.mainCount > 0 && unilateralMains == state.mainCount) ? 1 : 0,
            negativeDistinctMovements: -Set(state.movements.compactMap { $0.exercise.smartMetadata?.movement }).count,
            timeBucket: distance / 180,
            preferenceCost: state.preferenceCost,
            timeDistance: distance,
            movementCount: state.movements.count
        )
    }

    private func precedesIncomplete(_ first: SmartBudgetState, _ second: SmartBudgetState,
                                    configuration: SmartWorkoutConfiguration, desiredMask: Int) -> Bool {
        let policy = SmartMovementPolicy()
        let firstTuple = (
            -first.seconds,
            first.movements.filter { policy.isOffTargetMovement($0.exercise, targets: configuration.targetMuscleGroups) }.count,
            (desiredMask & ~first.patternMask).nonzeroBitCount,
            first.movements.count,
            first.preferenceCost
        )
        let secondTuple = (
            -second.seconds,
            second.movements.filter { policy.isOffTargetMovement($0.exercise, targets: configuration.targetMuscleGroups) }.count,
            (desiredMask & ~second.patternMask).nonzeroBitCount,
            second.movements.count,
            second.preferenceCost
        )
        return firstTuple < secondTuple
    }
}
