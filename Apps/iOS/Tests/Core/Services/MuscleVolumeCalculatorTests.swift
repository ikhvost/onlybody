import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct MuscleVolumeCalculatorTests {
    private let calendar = Calendar(identifier: .gregorian)
    private let today = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 6, day: 30, hour: 18).date!

    private let profiles: [String: ExerciseMuscleProfile] = [
        "Bench": ExerciseMuscleProfile(primary: ["Chest", "Triceps"], secondary: ["Shoulders", "Chest"], isFullBody: false),
        "Row": ExerciseMuscleProfile(primary: ["Back"], secondary: ["Biceps", "Shoulders"], isFullBody: false),
        "Squat": ExerciseMuscleProfile(primary: ["Quads", "Glutes"], secondary: ["Core"], isFullBody: false),
        "Curl": ExerciseMuscleProfile(primary: ["Biceps"], secondary: [], isFullBody: false),
    ]

    private func makeSession(daysAgo: Int, items: [SessionItemSnapshot]) -> SessionSnapshot {
        let date = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
        return SessionSnapshot(date: date, workoutName: "Workout", items: items)
    }

    @Test
    func sevenDayWindowIncludesTodayAndSixDaysAgoAndExcludesSevenDaysAgoAndFuture() {
        let sessions = [
            makeSession(daysAgo: -1, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [10, 10])]),
            makeSession(daysAgo: 0, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [12, 10, 8])]),
            makeSession(daysAgo: 6, items: [SessionItemSnapshot(exerciseName: "Row", setReps: [10, 10])]),
            makeSession(daysAgo: 7, items: [SessionItemSnapshot(exerciseName: "Squat", setReps: [10, 10, 10, 10])]),
        ]

        let summary = MuscleVolumeCalculator(profiles: profiles).calculate(
            sessions: sessions,
            period: .week,
            today: today,
            calendar: calendar
        )

        #expect(summary.period == .week)
        #expect(summary.sessionCount == 2)
        #expect(summary.totalSets == 5)
        #expect(summary.entry(for: .chest)?.primarySets == 3)
        #expect(summary.entry(for: .back)?.primarySets == 2)
        #expect(summary.entry(for: .quads) == nil)
    }

    @Test
    func thirtyDayWindowIncludesTwentyNineDaysAgoAndExcludesThirtyDaysAgo() {
        let sessions = [
            makeSession(daysAgo: 29, items: [SessionItemSnapshot(exerciseName: "Squat", setReps: [10, 10, 10])]),
            makeSession(daysAgo: 30, items: [SessionItemSnapshot(exerciseName: "Curl", setReps: [12, 12])]),
        ]

        let summary = MuscleVolumeCalculator(profiles: profiles).calculate(
            sessions: sessions,
            period: .month,
            today: today,
            calendar: calendar
        )

        #expect(summary.period == .month)
        #expect(summary.sessionCount == 1)
        #expect(summary.totalSets == 3)
        #expect(summary.entry(for: .quads)?.primarySets == 3)
        #expect(summary.entry(for: .biceps) == nil)
    }

    @Test
    func accumulatesPrimaryAndSecondaryWithoutDoubleCountingAndPreservesTotalSets() {
        let sessions = [
            makeSession(daysAgo: 0, items: [
                SessionItemSnapshot(exerciseName: "Bench", setReps: [12, 10, 8]),
                SessionItemSnapshot(exerciseName: "Row", setReps: [10, 10]),
            ]),
            makeSession(daysAgo: 2, items: [
                SessionItemSnapshot(exerciseName: "Unknown Exercise", setReps: [10]),
                SessionItemSnapshot(exerciseName: "Squat", setReps: []),
                SessionItemSnapshot(exerciseName: "", setReps: [10, 10]),
            ]),
        ]

        let summary = MuscleVolumeCalculator(profiles: profiles).calculate(
            sessions: sessions,
            period: .week,
            today: today,
            calendar: calendar
        )

        // totalSets counts each completed item once (3 + 2 + 1 = 6), never multiplied by primary muscles.
        #expect(summary.totalSets == 6)
        #expect(summary.sessionCount == 2)
        #expect(summary.entry(for: .chest)?.primarySets == 3)
        #expect(summary.entry(for: .chest)?.secondarySets == 0)
        #expect(summary.entry(for: .triceps)?.primarySets == 3)
        #expect(summary.entry(for: .back)?.primarySets == 2)
        #expect(summary.entry(for: .biceps)?.primarySets == 0)
        #expect(summary.entry(for: .biceps)?.secondarySets == 2)
        #expect(summary.entry(for: .shoulders)?.secondarySets == 5)
    }

    @Test
    func assignsRelativeIntensityTiersAndSortsDeterministically() {
        let sessions = [
            makeSession(daysAgo: 0, items: [
                SessionItemSnapshot(exerciseName: "Bench", setReps: Array(repeating: 10, count: 9)),
                SessionItemSnapshot(exerciseName: "Row", setReps: Array(repeating: 10, count: 4)),
                SessionItemSnapshot(exerciseName: "Curl", setReps: Array(repeating: 10, count: 3)),
            ]),
        ]

        // Primary: Chest 9, Triceps 9, Back 4, Biceps 3; Secondary: Shoulders 13 (9 + 4), Biceps 4 -> Biceps (3 primary, 4 secondary).
        // Let's also verify supporting-only via Shoulders (0 primary, 13 secondary).
        let summary = MuscleVolumeCalculator(profiles: profiles).calculate(
            sessions: sessions,
            period: .week,
            today: today,
            calendar: calendar
        )

        #expect(summary.maxPrimarySets == 9)
        #expect(summary.intensity(for: .chest) == .high)
        #expect(summary.intensity(for: .triceps) == .high)
        #expect(summary.intensity(for: .back) == .medium)
        #expect(summary.intensity(for: .biceps) == .low)
        #expect(summary.intensity(for: .shoulders) == .supporting)
        #expect(summary.intensity(for: .calves) == .none)

        let muscles = summary.entries.map(\.muscle)
        #expect(muscles == [.chest, .triceps, .back, .biceps, .shoulders])
        #expect(summary.primaryEntries.map(\.muscle) == [.chest, .triceps, .back, .biceps])
        #expect(summary.supportingOnlyEntries.map(\.muscle) == [.shoulders])
    }
}
