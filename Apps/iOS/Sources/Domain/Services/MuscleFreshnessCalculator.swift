import Foundation

/// Computes elapsed recovery time and freshness tiers for each muscle group from session history.
nonisolated struct MuscleFreshnessCalculator: Sendable {
    static let fatiguedThresholdHours = 24
    static let recoveringThresholdHours = 48

    var profiles: [String: ExerciseMuscleProfile] = ExerciseMuscleCatalog.profiles

    private struct PrimaryRecord {
        var date: Date
        var sets: Int
        var workoutName: String
    }

    private struct SessionActivity {
        var primarySets: [MuscleGroup: Int] = [:]
        var secondaryMuscles: Set<MuscleGroup> = []
    }

    func calculate(sessions: [SessionSnapshot], now: Date = .now) -> MuscleFreshnessSummary {
        var latestPrimary: [MuscleGroup: PrimaryRecord] = [:]
        var latestSecondary: [MuscleGroup: Date] = [:]

        for session in sessions where session.date <= now {
            let activity = collectActivity(in: session)
            mergePrimary(activity.primarySets, session: session, into: &latestPrimary)
            mergeSecondary(activity.secondaryMuscles, date: session.date, into: &latestSecondary)
        }

        let entries = MuscleGroup.allCases.map { muscle -> MuscleFreshnessEntry in
            makeEntry(
                muscle: muscle,
                primary: latestPrimary[muscle],
                secondaryDate: latestSecondary[muscle],
                now: now
            )
        }.sorted(by: Self.isOrderedBefore)

        return MuscleFreshnessSummary(entries: entries)
    }

    private func collectActivity(in session: SessionSnapshot) -> SessionActivity {
        var activity = SessionActivity()

        for item in session.items where !item.exerciseName.isEmpty && !item.setReps.isEmpty {
            guard let profile = profiles[item.exerciseName] else { continue }
            let primaryGroups = Set(profile.primary.compactMap(MuscleGroup.init(rawValue:)))
            let secondaryGroups = Set(profile.secondary.compactMap(MuscleGroup.init(rawValue:)))
                .subtracting(primaryGroups)

            let sets = item.setReps.count
            for muscle in primaryGroups {
                activity.primarySets[muscle, default: 0] += sets
            }
            activity.secondaryMuscles.formUnion(secondaryGroups)
        }

        activity.secondaryMuscles.subtract(activity.primarySets.keys)
        return activity
    }

    private func mergePrimary(
        _ setsByMuscle: [MuscleGroup: Int],
        session: SessionSnapshot,
        into latestPrimary: inout [MuscleGroup: PrimaryRecord]
    ) {
        for (muscle, sets) in setsByMuscle {
            guard let existing = latestPrimary[muscle] else {
                latestPrimary[muscle] = PrimaryRecord(date: session.date, sets: sets, workoutName: session.workoutName)
                continue
            }
            if session.date > existing.date {
                latestPrimary[muscle] = PrimaryRecord(date: session.date, sets: sets, workoutName: session.workoutName)
            } else if session.date == existing.date {
                let name = existing.workoutName.isEmpty ? session.workoutName : existing.workoutName
                latestPrimary[muscle] = PrimaryRecord(date: existing.date, sets: existing.sets + sets, workoutName: name)
            }
        }
    }

    private func mergeSecondary(
        _ muscles: Set<MuscleGroup>,
        date: Date,
        into latestSecondary: inout [MuscleGroup: Date]
    ) {
        for muscle in muscles {
            if let existing = latestSecondary[muscle], existing >= date {
                continue
            }
            latestSecondary[muscle] = date
        }
    }

    private func makeEntry(
        muscle: MuscleGroup,
        primary: PrimaryRecord?,
        secondaryDate: Date?,
        now: Date
    ) -> MuscleFreshnessEntry {
        let primaryHours = primary.map { Self.elapsedHours(since: $0.date, now: now) }
        let secondaryHours = secondaryDate.map { Self.elapsedHours(since: $0, now: now) }
        let workoutName = primary.flatMap { $0.workoutName.isEmpty ? nil : $0.workoutName }

        return MuscleFreshnessEntry(
            muscle: muscle,
            status: Self.status(for: primaryHours),
            lastPrimaryDate: primary?.date,
            lastPrimarySets: primary?.sets ?? 0,
            lastPrimaryWorkoutName: workoutName,
            lastSecondaryDate: secondaryDate,
            hoursSincePrimary: primaryHours,
            hoursSinceSecondary: secondaryHours
        )
    }

    private static func isOrderedBefore(_ lhs: MuscleFreshnessEntry, _ rhs: MuscleFreshnessEntry) -> Bool {
        switch (lhs.lastPrimaryDate, rhs.lastPrimaryDate) {
        case let (lhsDate?, rhsDate?):
            lhsDate != rhsDate ? lhsDate < rhsDate : lhs.muscle.rawValue < rhs.muscle.rawValue
        case (_?, nil):
            true
        case (nil, _?):
            false
        case (nil, nil):
            lhs.muscle.rawValue < rhs.muscle.rawValue
        }
    }

    private static func elapsedHours(since date: Date, now: Date) -> Int {
        max(0, Int(floor(now.timeIntervalSince(date) / 3600)))
    }

    private static func status(for hoursSincePrimary: Int?) -> MuscleFreshnessStatus {
        guard let hoursSincePrimary else { return .untrained }
        if hoursSincePrimary < fatiguedThresholdHours {
            return .fatigued
        }
        if hoursSincePrimary < recoveringThresholdHours {
            return .recovering
        }
        return .ready
    }
}
