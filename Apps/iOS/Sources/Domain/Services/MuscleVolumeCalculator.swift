import Foundation

/// Aggregates completed working sets per muscle group over a rolling calendar-day window.
nonisolated struct MuscleVolumeCalculator: Sendable {
    var profiles: [String: ExerciseMuscleProfile] = ExerciseMuscleCatalog.profiles

    func calculate(
        sessions: [SessionSnapshot],
        period: MuscleVolumePeriod,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> MuscleVolumeSummary {
        let todayStart = calendar.startOfDay(for: today)
        let windowStart = calendar.date(byAdding: .day, value: -(period.days - 1), to: todayStart) ?? todayStart

        var primaryCounts: [MuscleGroup: Int] = [:]
        var secondaryCounts: [MuscleGroup: Int] = [:]
        var sessionCount = 0
        var totalSets = 0

        for session in sessions {
            let sessionDay = calendar.startOfDay(for: session.date)
            guard sessionDay >= windowStart, sessionDay <= todayStart else { continue }

            var sessionHasCompletedSets = false
            for item in session.items where !item.exerciseName.isEmpty && !item.setReps.isEmpty {
                let sets = item.setReps.count
                totalSets += sets
                sessionHasCompletedSets = true

                guard let profile = profiles[item.exerciseName] else { continue }
                let primaryGroups = Set(profile.primary.compactMap(MuscleGroup.init(rawValue:)))
                let secondaryGroups = Set(profile.secondary.compactMap(MuscleGroup.init(rawValue:)))
                    .subtracting(primaryGroups)

                for muscle in primaryGroups {
                    primaryCounts[muscle, default: 0] += sets
                }
                for muscle in secondaryGroups {
                    secondaryCounts[muscle, default: 0] += sets
                }
            }

            if sessionHasCompletedSets {
                sessionCount += 1
            }
        }

        let maxPrimary = primaryCounts.values.max() ?? 0
        let activeMuscles = Set(primaryCounts.keys).union(secondaryCounts.keys)
        let entries = activeMuscles.map { muscle in
            let primarySets = primaryCounts[muscle, default: 0]
            let secondarySets = secondaryCounts[muscle, default: 0]
            return MuscleVolumeEntry(
                muscle: muscle,
                primarySets: primarySets,
                secondarySets: secondarySets,
                intensity: Self.intensity(primarySets: primarySets, secondarySets: secondarySets, maxPrimary: maxPrimary)
            )
        }.sorted { lhs, rhs in
            if lhs.primarySets != rhs.primarySets {
                return lhs.primarySets > rhs.primarySets
            }
            if lhs.secondarySets != rhs.secondarySets {
                return lhs.secondarySets > rhs.secondarySets
            }
            return lhs.muscle.rawValue < rhs.muscle.rawValue
        }

        return MuscleVolumeSummary(
            period: period,
            sessionCount: sessionCount,
            totalSets: totalSets,
            maxPrimarySets: maxPrimary,
            entries: entries
        )
    }

    private static func intensity(
        primarySets: Int,
        secondarySets: Int,
        maxPrimary: Int
    ) -> MuscleVolumeIntensity {
        guard primarySets > 0 else {
            return secondarySets > 0 ? .supporting : .none
        }
        guard maxPrimary > 0 else { return .none }
        if primarySets * 3 > maxPrimary * 2 {
            return .high
        }
        if primarySets * 3 > maxPrimary {
            return .medium
        }
        return .low
    }
}
