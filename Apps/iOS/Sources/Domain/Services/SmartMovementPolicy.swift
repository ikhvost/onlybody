import Foundation

/// Movement-pattern eligibility, soft balance preferences, and execution ordering for Smart Select.
nonisolated struct SmartMovementPolicy: Sendable {
    private static let mainMovementOrder: [SmartMovement: Int] = [
        .squat: 0, .hinge: 1, .push: 2, .pull: 3
    ]

    private static let accessoryMovementOrder: [SmartMovement: Int] = [
        .push: 0, .pull: 0, .abduction: 1, .adduction: 1, .raise: 1, .curl: 2, .extension: 2, .calf: 3
    ]

    func isEligibleForTargets(_ exercise: ExerciseSnapshot, targets: [String]) -> Bool {
        guard let metadata = exercise.smartMetadata else { return false }
        if exercise.muscleProfile.isFullBody && targets != ["Full Body"] {
            if metadata.movement == .locomotion { return false }
            let targetMuscles = SmartTargetPolicy().muscles(for: targets)
            if !targetMuscles.isEmpty && !Set(exercise.primaryMuscles).isSubset(of: targetMuscles) {
                return false
            }
        }
        return true
    }

    func isOffTargetMovement(_ exercise: ExerciseSnapshot, targets: [String]) -> Bool {
        guard let movement = exercise.smartMetadata?.movement else { return false }
        switch targets {
        case ["Upper"]:
            return [.squat, .hinge, .core, .calf, .abduction, .adduction, .locomotion].contains(movement)
        case ["Lower"]:
            return [.push, .pull, .core, .locomotion].contains(movement)
        default:
            return false
        }
    }

    func desiredPatternMask(targets: [String], available: [ExerciseSnapshot]) -> Int {
        switch targets {
        case ["Full Body"]:
            return fullBodyDesiredMask(available: available)
        case ["Upper"]:
            return pairDesiredMask(first: .push, second: .pull, available: available)
        case ["Lower"]:
            return pairDesiredMask(first: .squat, second: .hinge, available: available)
        default:
            return 0
        }
    }

    func patternMask(for movements: [GeneratedMovement], targets: [String], desiredMask: Int) -> Int {
        guard desiredMask != 0 else { return 0 }
        let mask = movements.reduce(0) { partial, movement in
            partial | movementBit(for: movement.exercise, targets: targets)
        }
        return mask & desiredMask
    }

    func executionOrder(_ first: ExerciseSnapshot, _ second: ExerciseSnapshot,
                        mainSeed: UInt64, accessorySeed: UInt64) -> Bool {
        let firstTier = executionTier(for: first)
        let secondTier = executionTier(for: second)
        if firstTier != secondTier { return firstTier < secondTier }
        let firstRank = movementRank(for: first, tier: firstTier)
        let secondRank = movementRank(for: second, tier: secondTier)
        if firstRank != secondRank { return firstRank < secondRank }
        let seed = first.smartMetadata?.role == .main ? mainSeed : accessorySeed
        let clock = SmartPlanningClock()
        let firstScore = clock.stableScore(first.name, seed: seed)
        let secondScore = clock.stableScore(second.name, seed: seed)
        return firstScore == secondScore ? first.name < second.name : firstScore < secondScore
    }

    private func fullBodyDesiredMask(available: [ExerciseSnapshot]) -> Int {
        let mainMovements = Set(available.compactMap { exercise -> SmartMovement? in
            guard exercise.smartMetadata?.role == .main, !isOffTargetMovement(exercise, targets: ["Full Body"]) else { return nil }
            return exercise.smartMetadata?.movement
        })
        let allMovements = Set(available.compactMap { $0.smartMetadata?.movement })
        var mask = 0
        if mainMovements.contains(.push) { mask |= 1 << 0 }
        if mainMovements.contains(.pull) { mask |= 1 << 1 }
        if !mainMovements.isDisjoint(with: [.squat, .hinge]) { mask |= 1 << 2 }
        if allMovements.contains(.core) { mask |= 1 << 3 }
        return mask
    }

    private func pairDesiredMask(first: SmartMovement, second: SmartMovement, available: [ExerciseSnapshot]) -> Int {
        let movements = Set(available.compactMap { $0.smartMetadata?.movement })
        var mask = 0
        if movements.contains(first) { mask |= 1 << 0 }
        if movements.contains(second) { mask |= 1 << 1 }
        return mask
    }

    private func movementBit(for exercise: ExerciseSnapshot, targets: [String]) -> Int {
        guard let metadata = exercise.smartMetadata else { return 0 }
        switch targets {
        case ["Full Body"]:
            var bits = metadata.movement == .core ? (1 << 3) : 0
            if metadata.role == .main {
                if metadata.movement == .push { bits |= 1 << 0 }
                if metadata.movement == .pull { bits |= 1 << 1 }
                if metadata.movement == .squat || metadata.movement == .hinge { bits |= 1 << 2 }
            }
            return bits
        case ["Upper"]:
            return (metadata.movement == .push ? 1 << 0 : 0) | (metadata.movement == .pull ? 1 << 1 : 0)
        case ["Lower"]:
            return (metadata.movement == .squat ? 1 << 0 : 0) | (metadata.movement == .hinge ? 1 << 1 : 0)
        default:
            return 0
        }
    }

    private func executionTier(for exercise: ExerciseSnapshot) -> Int {
        guard let metadata = exercise.smartMetadata else { return 4 }
        if metadata.role == .main {
            return metadata.repetitionRule == .total ? 0 : 1
        }
        switch metadata.movement {
        case .core: return 3
        case .locomotion: return 4
        default: return 2
        }
    }

    private func movementRank(for exercise: ExerciseSnapshot, tier: Int) -> Int {
        guard let movement = exercise.smartMetadata?.movement else { return 4 }
        if tier <= 1 { return Self.mainMovementOrder[movement] ?? 4 }
        if tier == 2 { return Self.accessoryMovementOrder[movement] ?? 4 }
        return 0
    }
}
