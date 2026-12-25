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
        "Hinge": ExerciseMuscleProfile(primary: ["Hamstrings"], secondary: ["Glutes"], isFullBody: false),
        "Curl": ExerciseMuscleProfile(primary: ["Biceps"], secondary: [], isFullBody: false),
        "Overhead": ExerciseMuscleProfile(primary: ["Shoulders"], secondary: ["Triceps"], isFullBody: false),
    ]

    private func makeSession(secondsAgo: TimeInterval, items: [SessionItemSnapshot]) -> SessionSnapshot {
        SessionSnapshot(date: now.addingTimeInterval(-secondsAgo), workoutName: "Workout", items: items)
    }

    @Test
    func recoveryHoursAssign72ToLargeMusclesAnd48ToOthers() {
        let largeMuscles: Set<MuscleGroup> = [.chest, .back, .quads, .glutes, .hamstrings]
        for muscle in MuscleGroup.allCases {
            let expected = largeMuscles.contains(muscle) ? 72 : 48
            #expect(MuscleFreshnessCalculator.recoveryHours(for: muscle) == expected)
        }
    }

    @Test
    func emptyHistoryReturnsAllMuscleGroupsAsUntrainedAlphabetically() {
        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: [], now: now)

        #expect(!summary.hasTrainedMuscles)
        #expect(summary.entries.count == MuscleGroup.allCases.count)
        #expect(Set(summary.entries.map(\.muscle)) == Set(MuscleGroup.allCases))
        #expect(summary.entries.allSatisfy { $0.status == .untrained && $0.lastPrimaryDate == nil && $0.hoursSincePrimary == nil })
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
    func classifiesExact72HourBoundariesForLargeMuscleGroups() {
        let sessions = [
            makeSession(secondsAgo: 23 * 3600 + 59 * 60, items: [SessionItemSnapshot(exerciseName: "Row", setReps: [10])]),
            makeSession(secondsAgo: 24 * 3600, items: [SessionItemSnapshot(exerciseName: "Squat", setReps: [10])]),
            makeSession(secondsAgo: 48 * 3600, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [10])]),
            makeSession(secondsAgo: 71 * 3600 + 59 * 60, items: [SessionItemSnapshot(exerciseName: "Hinge", setReps: [10])]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(summary.entry(for: .back)?.status == .fatigued)
        #expect(summary.entry(for: .quads)?.status == .recovering)
        #expect(summary.entry(for: .glutes)?.status == .recovering)
        #expect(summary.entry(for: .chest)?.status == .recovering)
        #expect(summary.entry(for: .chest)?.hoursSincePrimary == 48)
        #expect(summary.entry(for: .triceps)?.status == .ready)
        #expect(summary.entry(for: .hamstrings)?.status == .recovering)
        #expect(summary.entry(for: .hamstrings)?.hoursSincePrimary == 71)

        let at72Hours = MuscleFreshnessCalculator(profiles: profiles).calculate(
            sessions: [
                makeSession(secondsAgo: 72 * 3600, items: [
                    SessionItemSnapshot(exerciseName: "Bench", setReps: [10]),
                    SessionItemSnapshot(exerciseName: "Row", setReps: [10]),
                    SessionItemSnapshot(exerciseName: "Squat", setReps: [10]),
                    SessionItemSnapshot(exerciseName: "Hinge", setReps: [10]),
                ]),
            ],
            now: now
        )

        #expect(at72Hours.entry(for: .chest)?.status == .ready)
        #expect(at72Hours.entry(for: .triceps)?.status == .ready)
        #expect(at72Hours.entry(for: .back)?.status == .ready)
        #expect(at72Hours.entry(for: .quads)?.status == .ready)
        #expect(at72Hours.entry(for: .glutes)?.status == .ready)
        #expect(at72Hours.entry(for: .hamstrings)?.status == .ready)
    }

    @Test
    func sortsReadyStandardMuscleBeforeRecoveringLargeMuscle() {
        let sessions = [
            makeSession(secondsAgo: 60 * 3600, items: [SessionItemSnapshot(exerciseName: "Row", setReps: [10])]),
            makeSession(secondsAgo: 50 * 3600, items: [SessionItemSnapshot(exerciseName: "Curl", setReps: [10])]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(summary.entry(for: .biceps)?.status == .ready)
        #expect(summary.entry(for: .back)?.status == .recovering)
        #expect(summary.trainedEntries.map(\.muscle) == [.biceps, .back])
    }

    @Test
    func ignoresFutureSessionsEmptySetsEmptyNamesUnknownAndSecondaryOnlyWork() {
        let sessions = [
            makeSession(secondsAgo: -3600, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [10, 10])]),
            makeSession(secondsAgo: 3600, items: [
                SessionItemSnapshot(exerciseName: "Row", setReps: []),
                SessionItemSnapshot(exerciseName: "", setReps: [10, 10]),
                SessionItemSnapshot(exerciseName: "Unknown", setReps: [10, 10]),
                SessionItemSnapshot(exerciseName: "Row", setReps: [10, 10]),
            ]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(summary.entry(for: .back)?.status == .fatigued)
        #expect(summary.entry(for: .chest)?.status == .untrained)
        // Biceps and Shoulders were only secondary in Row.
        #expect(summary.entry(for: .biceps)?.status == .untrained)
        #expect(summary.entry(for: .shoulders)?.status == .untrained)
    }

    @Test
    func usesMostRecentPrimarySessionDateAcrossHistory() {
        let sessions = [
            makeSession(secondsAgo: 100 * 3600, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [10, 10])]),
            makeSession(secondsAgo: 30 * 3600, items: [SessionItemSnapshot(exerciseName: "Bench", setReps: [12, 10])]),
        ]

        let summary = MuscleFreshnessCalculator(profiles: profiles).calculate(sessions: sessions, now: now)

        #expect(summary.entry(for: .chest)?.status == .recovering)
        #expect(summary.entry(for: .chest)?.hoursSincePrimary == 30)
        #expect(summary.entry(for: .chest)?.lastPrimaryDate == now.addingTimeInterval(-30 * 3600))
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
        let untrained = summary.entries.filter { $0.status == .untrained }.map(\.muscle.rawValue)
        #expect(untrained == untrained.sorted())
        #expect(summary.entries.prefix(4).map(\.muscle) == [.back, .glutes, .quads, .biceps])
    }
}
