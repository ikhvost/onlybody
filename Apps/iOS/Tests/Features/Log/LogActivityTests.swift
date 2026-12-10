import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct LogActivityTests {
    private let calendar = Calendar.current

    private func makeSession(daysAgo: Int) -> SessionSnapshot {
        let date = calendar.date(byAdding: .day, value: -daysAgo, to: Date())!
        var session = SessionSnapshot()
        session.date = date
        return session
    }

    // MARK: - Load populates stats

    @Test
    func loadPopulatesStatsFromSessions() async throws {
        var fixedCalendar = Calendar(identifier: .gregorian)
        fixedCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let wednesday = try #require(fixedCalendar.date(from: DateComponents(year: 2026, month: 6, day: 3, hour: 12)))
        let tuesday = try #require(fixedCalendar.date(from: DateComponents(year: 2026, month: 6, day: 2, hour: 12)))
        let monday = try #require(fixedCalendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 12)))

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
        var fixedCalendar = Calendar(identifier: .gregorian)
        fixedCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let wednesday = try #require(fixedCalendar.date(from: DateComponents(year: 2026, month: 6, day: 3, hour: 12)))
        let monday = try #require(fixedCalendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 12)))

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

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        #expect(viewModel.stats.current == 0)
        #expect(viewModel.stats.longest == 0)
        #expect(viewModel.stats.total == 0)
    }

    // MARK: - Heatmap dimensions

    @Test
    func heatmapHasSevenRows() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        #expect(viewModel.heatmap.count == 7)
    }

    @Test
    func heatmapHasTwentyColumns() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        for row in viewModel.heatmap {
            #expect(row.count == 20)
        }
    }

    // MARK: - Heatmap cells reflect sessions

    @Test
    func sessionTodayMarksHeatmapCell() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [makeSession(daysAgo: 0)]

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        let todayStart = calendar.startOfDay(for: Date())
        let weekday = calendar.component(.weekday, from: todayStart)
        let todayRow = (weekday + 5) % 7

        #expect(viewModel.heatmap[todayRow][19])
    }

    @Test
    func emptySessionsProducesAllFalseHeatmap() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        for row in viewModel.heatmap {
            for cell in row {
                #expect(!cell)
            }
        }
    }

    // MARK: - isLoading

    @Test
    func loadSetsAndClearsIsLoading() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        #expect(!viewModel.isLoading)
    }

    // MARK: - Error handling

    @Test
    func repositoryErrorSetsErrorMessage() async {
        let repo = MockSessionRepository()
        repo.shouldThrow = true

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        #expect(viewModel.errorMessage != nil)
        #expect(!viewModel.isLoading)
    }

    @Test
    func successfulLoadClearsErrorMessage() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = []

        let viewModel = LogViewModel(sessions: repo)
        await viewModel.load()

        #expect(viewModel.errorMessage == nil)
    }
}
