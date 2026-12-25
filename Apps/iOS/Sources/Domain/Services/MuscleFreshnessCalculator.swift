import Foundation

/// Computes elapsed recovery time and freshness tiers for each muscle group from session history.
nonisolated struct MuscleFreshnessCalculator: Sendable {
    static let fatiguedThresholdHours = 24
    static let standardRecoveryHours = 48
    static let largeMuscleRecoveryHours = 72

    static func recoveryHours(for muscle: MuscleGroup) -> Int {
        switch muscle {
        case .chest, .back, .quads, .glutes, .hamstrings:
            largeMuscleRecoveryHours
        case .shoulders, .biceps, .triceps, .forearms, .serratus, .hipFlexors, .adductors, .core, .calves:
            standardRecoveryHours
        }
    }

    var profiles: [String: ExerciseMuscleProfile] = ExerciseMuscleCatalog.profiles

    func calculate(sessions: [SessionSnapshot], now: Date = .now) -> MuscleFreshnessSummary {
        var latestPrimary: [MuscleGroup: Date] = [:]

        for session in sessions where session.date <= now {
            let primaryMuscles = primaryMuscles(in: session)
            for muscle in primaryMuscles {
                if let existing = latestPrimary[muscle], existing >= session.date {
                    continue
                }
                latestPrimary[muscle] = session.date
            }
        }

        let entries = MuscleGroup.allCases.map { muscle -> MuscleFreshnessEntry in
            let lastDate = latestPrimary[muscle]
            let hours = lastDate.map { Self.elapsedHours(since: $0, now: now) }
            return MuscleFreshnessEntry(
                muscle: muscle,
                status: Self.status(for: muscle, hoursSincePrimary: hours),
                lastPrimaryDate: lastDate,
                hoursSincePrimary: hours
            )
        }.sorted(by: Self.isOrderedBefore)

        return MuscleFreshnessSummary(entries: entries)
    }

    private func primaryMuscles(in session: SessionSnapshot) -> Set<MuscleGroup> {
        var muscles: Set<MuscleGroup> = []
        for item in session.items where !item.exerciseName.isEmpty && !item.setReps.isEmpty {
            guard let profile = profiles[item.exerciseName] else { continue }
            muscles.formUnion(profile.primary.compactMap(MuscleGroup.init(rawValue:)))
        }
        return muscles
    }

    private static func isOrderedBefore(_ lhs: MuscleFreshnessEntry, _ rhs: MuscleFreshnessEntry) -> Bool {
        switch (lhs.lastPrimaryDate, rhs.lastPrimaryDate) {
        case let (lhsDate?, rhsDate?):
            if lhs.status != rhs.status {
                return lhs.status < rhs.status
            }
            return lhsDate != rhsDate ? lhsDate < rhsDate : lhs.muscle.rawValue < rhs.muscle.rawValue
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        case (nil, nil):
            return lhs.muscle.rawValue < rhs.muscle.rawValue
        }
    }

    private static func elapsedHours(since date: Date, now: Date) -> Int {
        max(0, Int(floor(now.timeIntervalSince(date) / 3600)))
    }

    private static func status(for muscle: MuscleGroup, hoursSincePrimary: Int?) -> MuscleFreshnessStatus {
        guard let hoursSincePrimary else { return .untrained }
        if hoursSincePrimary < fatiguedThresholdHours {
            return .fatigued
        }
        if hoursSincePrimary < recoveryHours(for: muscle) {
            return .recovering
        }
        return .ready
    }
}
