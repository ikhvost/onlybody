import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct LogActivityTests {
    private let fixedCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    // Wednesday, June 3, 2026 12:00 UTC.
    private let fixedNow = Date(timeIntervalSince1970: 1_780_488_000)

    private let profiles: [String: ExerciseMuscleProfile] = [
        "Fixture Push": ExerciseMuscleProfile(primary: ["Chest", "Triceps"], secondary: ["Shoulders"], isFullBody: false),
        "Fixture Squat": ExerciseMuscleProfile(primary: ["Quads", "Glutes"], secondary: ["Core"], isFullBody: false),
    ]

    private func makeSession(daysAgo: Int, items: [SessionItemSnapshot] = []) throws -> SessionSnapshot {
        let date = try #require(fixedCalendar.date(byAdding: .day, value: -daysAgo, to: fixedNow))
        var session = SessionSnapshot()
        session.date = date
        session.items = items
        return session
    }

    // MARK: - Load populates stats

    @Test
    func loadPopulatesStatsFromSessions() async throws {
        let wednesday = fixedNow
        let tuesday = try #require(fixedCalendar.date(byAdding: .day, value: -1, to: wednesday))
        let monday = try #require(fixedCalendar.date(byAdding: .day, value: -2, to: wednesday))

        let repo = MockSessionRepository()
        repo.stubbedSessions = [
            SessionSnapshot(date: monday),
            SessionSnapshot(date: tuesday),
            SessionSnapshot(date: wednesday),
        ]

        let viewModel = LogViewModel(sessions: repo, now: { wednesday }, calendar: fixedCalendar)
        await viewModel.load()

        #expect(viewModel.stats.current == 1)
        #expect(viewModel.stats.longest == 1)
        #expect(viewModel.stats.total == 3)
        #expect(viewModel.stats.currentWeekCompleted == 3)
        #expect(viewModel.stats.weeklyGoal == 3)
    }

    @Test
    func changingWeeklyGoalRecalculatesStatsFromLogAndSharedPreferences() async throws {
        let wednesday = fixedNow
        let monday = try #require(fixedCalendar.date(byAdding: .day, value: -2, to: wednesday))

        let repo = MockSessionRepository()
        repo.stubbedSessions = [
            SessionSnapshot(date: monday),
            SessionSnapshot(date: wednesday),
        ]

        let preferences = WorkoutPreferences()
        let viewModel = LogViewModel(
            sessions: repo,
            preferences: preferences,
            now: { wednesday },
            calendar: fixedCalendar
        )
        await viewModel.load()

        #expect(viewModel.stats.current == 0)
        #expect(viewModel.stats.currentWeekCompleted == 2)
        #expect(viewModel.stats.weeklyGoal == 3)

        viewModel.weeklyStreakGoal = 2
        #expect(preferences.weeklyStreakGoal == 2)
        #expect(viewModel.stats.current == 1)
        #expect(viewModel.stats.longest == 1)
        #expect(viewModel.stats.weeklyGoal == 2)

        preferences.weeklyStreakGoal = 4
        #expect(viewModel.stats.current == 0)
        #expect(viewModel.stats.weeklyGoal == 4)
    }

    @Test
    func emptySessionsProducesZeroStats() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar)
        await viewModel.load()

        #expect(viewModel.stats.current == 0)
        #expect(viewModel.stats.longest == 0)
        #expect(viewModel.stats.total == 0)
    }

    // MARK: - Heatmap dimensions & cells

    @Test
    func emptySessionsProducesEmptySevenByTwentyHeatmap() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar)
        await viewModel.load()

        #expect(viewModel.heatmap.count == 7)
        for row in viewModel.heatmap {
            #expect(row.count == 20)
            #expect(row.allSatisfy { !$0 })
        }
    }

    @Test
    func sessionTodayMarksHeatmapCell() async throws {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [try makeSession(daysAgo: 0)]

        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar)
        await viewModel.load()

        let weekday = fixedCalendar.component(.weekday, from: fixedNow)
        let todayRow = (weekday + 5) % 7

        #expect(viewModel.heatmap[todayRow][19])
    }

    // MARK: - Error handling

    @Test
    func successfulLoadClearsErrorMessage() async {
        let repo = MockSessionRepository()
        repo.shouldThrow = true
        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar)

        await viewModel.load()
        #expect(viewModel.errorMessage != nil)

        repo.shouldThrow = false
        await viewModel.load()
        #expect(viewModel.errorMessage == nil)
    }

    // MARK: - Muscle volume

    @Test
    func loadPopulatesSevenDayMuscleVolumeAndPeriodSwitchExpandsToThirtyDays() async throws {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [
            try makeSession(daysAgo: 1, items: [SessionItemSnapshot(exerciseName: "Fixture Push", setReps: [12, 10, 10])]),
            try makeSession(daysAgo: 14, items: [SessionItemSnapshot(exerciseName: "Fixture Squat", setReps: [10, 10, 10, 10])]),
        ]

        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar, muscleProfiles: profiles)
        await viewModel.load()

        #expect(viewModel.selectedMusclePeriod == .week)
        #expect(viewModel.muscleVolume.totalSets == 3)
        #expect(viewModel.muscleVolume.entry(for: .chest)?.primarySets == 3)
        #expect(viewModel.muscleVolume.entry(for: .quads) == nil)

        viewModel.toggleSelectedMuscle(.chest)
        #expect(viewModel.selectedMuscle == .chest)

        viewModel.selectMusclePeriod(.month)
        #expect(viewModel.selectedMusclePeriod == .month)
        #expect(viewModel.selectedMuscle == nil)
        #expect(viewModel.muscleVolume.totalSets == 7)
        #expect(viewModel.muscleVolume.entry(for: .quads)?.primarySets == 4)
    }

    @Test
    func toggleSelectedMuscleTogglesSelectionAndLoadClearsStaleSelection() async throws {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [
            try makeSession(daysAgo: 0, items: [SessionItemSnapshot(exerciseName: "Fixture Push", setReps: [10, 10])]),
        ]

        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar, muscleProfiles: profiles)
        await viewModel.load()

        viewModel.toggleSelectedMuscle(.chest)
        #expect(viewModel.selectedMuscle == .chest)
        viewModel.toggleSelectedMuscle(.chest)
        #expect(viewModel.selectedMuscle == nil)

        viewModel.toggleSelectedMuscle(.chest)
        repo.stubbedSessions = [
            try makeSession(daysAgo: 0, items: [SessionItemSnapshot(exerciseName: "Fixture Squat", setReps: [10, 10])]),
        ]
        await viewModel.load()
        #expect(viewModel.selectedMuscle == nil)
    }

    // MARK: - Muscle freshness

    @Test
    func loadPopulatesFreshnessAndModeSwitchingClearsSelection() async throws {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [
            try makeSession(daysAgo: 3, items: [SessionItemSnapshot(exerciseName: "Fixture Squat", setReps: [10, 10])]),
            SessionSnapshot(
                date: fixedNow.addingTimeInterval(-6 * 3600),
                workoutName: "Push Day",
                items: [SessionItemSnapshot(exerciseName: "Fixture Push", setReps: [12, 10, 8])]
            ),
        ]

        let viewModel = LogViewModel(sessions: repo, now: { fixedNow }, calendar: fixedCalendar, muscleProfiles: profiles)
        await viewModel.load()

        #expect(viewModel.selectedMuscleMode == .volumeWeek)
        #expect(viewModel.muscleFreshness.entry(for: .chest)?.status == .fatigued)
        #expect(viewModel.muscleFreshness.entry(for: .chest)?.lastPrimaryWorkoutName == "Push Day")
        #expect(viewModel.muscleFreshness.entry(for: .chest)?.lastPrimarySets == 3)
        #expect(viewModel.muscleFreshness.entry(for: .quads)?.status == .ready)
        #expect(viewModel.muscleFreshness.entry(for: .quads)?.hoursSincePrimary == 72)
        #expect(viewModel.muscleFreshness.trainedEntries.map(\.muscle) == [.glutes, .quads, .chest, .triceps])

        viewModel.toggleSelectedMuscle(.chest)
        #expect(viewModel.selectedMuscle == .chest)

        viewModel.selectMuscleMode(.freshness)
        #expect(viewModel.selectedMuscleMode == .freshness)
        #expect(viewModel.selectedMuscle == nil)

        viewModel.toggleSelectedMuscle(.quads)
        #expect(viewModel.selectedMuscle == .quads)

        repo.stubbedSessions = [
            SessionSnapshot(
                date: fixedNow.addingTimeInterval(-6 * 3600),
                workoutName: "Push Day",
                items: [SessionItemSnapshot(exerciseName: "Fixture Push", setReps: [12, 10, 8])]
            ),
        ]
        await viewModel.load()
        #expect(viewModel.selectedMuscle == nil)

        viewModel.selectMusclePeriod(.month)
        #expect(viewModel.selectedMuscleMode == .volumeMonth)
        #expect(viewModel.selectedMusclePeriod == .month)
    }
}
