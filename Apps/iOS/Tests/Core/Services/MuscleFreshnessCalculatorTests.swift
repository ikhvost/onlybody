import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct MuscleFreshnessCalculatorTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private let profiles: [String: ExerciseMuscleProfile] = [
        "Bench": ExerciseMuscleProfile(primary: ["Chest", "Triceps"], secondary: ["Shoulders", "Chest"], isFullBody: false),
        "Row": ExerciseMuscleProfile(primary: ["Back"], secondary: ["Biceps", "Shoulders"], isFullBody: false),
        "Squat": ExerciseMuscleProfile(primary: ["Quads", "Glutes"], secondary: ["Core"], isFullBody: false),
        "Curl": ExerciseMuscleProfile(primary: ["Biceps"], secondary: [], isFullBody: false),
        "Overhead": ExerciseMuscleProfile(primary: ["Shoulders"], secondary: ["Triceps"], isFullBody: false),
    ]

    private func makeSession(secondsAgo: TimeInterval, workoutName: String = "Workout", items: [SessionItemSnapshot]) -> SessionSnapshot {
        SessionSnapshot(date: now.addingTimeInterval(-secondsAgo), workoutName: workoutName, items: items)
    }

    @Test
    func emptyHistoryReturnsAllMuscleGroupsAsUntrainedAlphabetically() {
        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: [], now: now)

        #expect(!summary.hasTrainedMuscles)
        #expect(summary.entries.count == MuscleGroup.allCases.count)
        #expect(Set(summary.entries.map(\.muscle)) == Set(MuscleGroup.allCases))
        #expect(summary.entries.allSatisfy { $0.status == .untrained && $0.lastPrimaryDate == nil && $0.lastPrimarySets == 0 })
        #expect(summary.entries.map(\.muscle.rawValue) == MuscleGroup.allCases.map(\.rawValue).sorted())
    }

    @Test
    func classifiesExactHourThresholdBoundaries() {
        let sessions = [
            makeSession(secondsAgo: 0, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [10])]),
            makeSession(secondsAgo: 23 * 3600 + 59 * 60, items: [SessionItemSnapshot(exerciseName: "Row", setReps: [10])]),
            makeSession(secondsAgo: 24 * 3600, items: [SessionItemSnapshot(exerciseName: "Squat", setReps: [10])]),
            makeSession(secondsAgo: 47 * 3600 + 59 * 60, items: [SessionItemSnapshot(exerciseName: "Curl", setReps: [10])]),
            makeSession(secondsAgo: 48 * 3600, items: [SessionItemSnapshot(exerciseName: "Overhead", setReps: [10])]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(summary.entry(for: .chest)?.status == .fatigued)
        #expect(summary.entry(for: .chest)?.hoursSincePrimary == 0)
        #expect(summary.entry(for: .back)?.status == .fatigued)
        #expect(summary.entry(for: .back)?.hoursSincePrimary == 23)
        #expect(summary.entry(for: .quads)?.status == .recovering)
        #expect(summary.entry(for: .quads)?.hoursSincePrimary == 24)
        #expect(summary.entry(for: .biceps)?.status == .recovering)
        #expect(summary.entry(for: .biceps)?.hoursSincePrimary == 47)
        #expect(summary.entry(for: .shoulders)?.status == .ready)
        #expect(summary.entry(for: .shoulders)?.hoursSincePrimary == 48)
        #expect(summary.entry(for: .calves)?.status == .untrained)
    }

    @Test
    func ignoresFutureSessionsEmptySetsEmptyNamesAndUnknownExercises() {
        let sessions = [
            makeSession(secondsAgo: -3600, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [10, 10])]),
            makeSession(secondsAgo: 3600, items: [
                SessionItemSnapshot(exerciseName: "Row", setReps: []),
                SessionItemSnapshot(exerciseName: "", setReps: [10, 10]),
                SessionItemSnapshot(exerciseName: "Unknown", setReps: [10, 10]),
            ]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(!summary.hasTrainedMuscles)
        #expect(summary.entry(for: .chest)?.status == .untrained)
        #expect(summary.entry(for: .back)?.status == .untrained)
    }

    @Test
    func keepsSecondaryWorkSeparateFromPrimaryStatusAndTracksMoreRecentSecondary() {
        let sessions = [
            makeSession(secondsAgo: 72 * 3600, workoutName: "Push A", items: [
                SessionItemSnapshot(exerciseName: "Bench", setReps: [10, 10, 10]),
            ]),
            makeSession(secondsAgo: 12 * 3600, workoutName: "Pull A", items: [
                SessionItemSnapshot(exerciseName: "Row", setReps: [10, 10]),
            ]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        // Shoulders only hit as secondary (never primary) stays untrained with secondary metadata.
        let shoulders = summary.entry(for: .shoulders)
        #expect(shoulders?.status == .untrained)
        #expect(shoulders?.lastPrimaryDate == nil)
        #expect(shoulders?.hoursSinceSecondary == 12)
        #expect(shoulders?.hasMoreRecentSecondary == true)

        // Chest was hit as primary 72h ago and also listed in its own secondary (deduplicated).
        let chest = summary.entry(for: .chest)
        #expect(chest?.status == .ready)
        #expect(chest?.lastSecondaryDate == nil)
        #expect(chest?.hasMoreRecentSecondary == false)

        // Biceps was hit as secondary 12h ago without any primary work.
        let biceps = summary.entry(for: .biceps)
        #expect(biceps?.status == .untrained)
        #expect(biceps?.hoursSinceSecondary == 12)
        #expect(biceps?.hasMoreRecentSecondary == true)
    }

    @Test
    func tracksMoreRecentSecondaryAfterEarlierPrimaryHit() {
        let sessions = [
            makeSession(secondsAgo: 72 * 3600, workoutName: "Arms", items: [
                SessionItemSnapshot(exerciseName: "Curl", setReps: [12, 12]),
            ]),
            makeSession(secondsAgo: 10 * 3600, workoutName: "Back", items: [
                SessionItemSnapshot(exerciseName: "Row", setReps: [10, 10]),
            ]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)
        let biceps = summary.entry(for: .biceps)
        #expect(biceps?.status == .ready)
        #expect(biceps?.hoursSincePrimary == 72)
        #expect(biceps?.hoursSinceSecondary == 10)
        #expect(biceps?.hasMoreRecentSecondary == true)
    }

    @Test
    func aggregatesSetsFromLatestPrimarySessionOnlyAndKeepsWorkoutName() {
        let sessions = [
            makeSession(secondsAgo: 100 * 3600, workoutName: "Old Upper", items: [
                SessionItemSnapshot(exerciseName: "Bench", setReps: [10, 10, 10, 10]),
            ]),
            makeSession(secondsAgo: 30 * 3600, workoutName: "Upper B", items: [
                SessionItemSnapshot(exerciseName: "Row", setReps: [10, 10]),
                SessionItemSnapshot(exerciseName: "Bench", setReps: [12, 10]),
                SessionItemSnapshot(exerciseName: "Overhead", setReps: [8, 8, 8]),
            ]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)
        let chest = summary.entry(for: .chest)
        #expect(chest?.status == .recovering)
        #expect(chest?.lastPrimarySets == 2)
        #expect(chest?.lastPrimaryWorkoutName == "Upper B")

        let triceps = summary.entry(for: .triceps)
        #expect(triceps?.lastPrimarySets == 2)
        #expect(triceps?.lastPrimaryWorkoutName == "Upper B")
        // Same session hit triceps as both primary (Bench) and secondary (Overhead); primary wins.
        #expect(triceps?.lastSecondaryDate == nil)
        #expect(triceps?.hasMoreRecentSecondary == false)
    }

    @Test
    func sortsLongestRestedTrainedFirstThenMostRecentThenUntrainedAlphabetically() {
        let sessions = [
            makeSession(secondsAgo: 5 * 24 * 3600, items: [SessionItemSnapshot(exerciseName: "Row", setReps: [10])]),
            makeSession(secondsAgo: 30 * 3600, items: [SessionItemSnapshot(exerciseName: "Squat", setReps: [10])]),
            makeSession(secondsAgo: 6 * 3600, items: [SessionItemSnapshot(exerciseName: "Curl", setReps: [10])]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(summary.trainedEntries.map(\.muscle) == [.back, .glutes, .quads, .biceps])
        #expect(summary.readyEntries.map(\.muscle) == [.back])
        #expect(summary.recoveringEntries.map(\.muscle) == [.glutes, .quads])
        #expect(summary.fatiguedEntries.map(\.muscle) == [.biceps])
        #expect(summary.entries.count == MuscleGroup.allCases.count)
        let untrainedNames = summary.untrainedEntries.map(\.muscle.rawValue)
        #expect(untrainedNames == untrainedNames.sorted())
        #expect(summary.entries.prefix(4).map(\.muscle) == [.back, .glutes, .quads, .biceps])
    }
}
