import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct StreakCalculatorTests {
    private let calculator = StreakCalculator()
    // 2026-06-03 12:00:00 UTC is a Wednesday.
    private let referenceWednesday = Date(timeIntervalSince1970: 1_780_488_000)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }

    private func date(year: Int, month: Int, day: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func makeSession(year: Int, month: Int, day: Int, hour: Int = 12) -> SessionSnapshot {
        var session = SessionSnapshot()
        session.date = date(year: year, month: month, day: day, hour: hour)
        return session
    }

    // MARK: - Empty

    @Test
    func emptySessionsReturnsAllZeroWithGoal() {
        let stats = calculator.calculate(sessions: [], today: referenceWednesday, calendar: calendar)

        #expect(stats.current == 0)
        #expect(stats.longest == 0)
        #expect(stats.total == 0)
        #expect(stats.currentWeekCompleted == 0)
        #expect(stats.weeklyGoal == 3)
    }

    // MARK: - Mon / Wed / Fri across consecutive weeks

    @Test
    func monWedFriAcrossThreeWeeksCountsThreeWeekStreak() {
        let sessions = [
            // Week of May 18
            makeSession(year: 2026, month: 5, day: 18),
            makeSession(year: 2026, month: 5, day: 20),
            makeSession(year: 2026, month: 5, day: 22),
            // Week of May 25
            makeSession(year: 2026, month: 5, day: 25),
            makeSession(year: 2026, month: 5, day: 27),
            makeSession(year: 2026, month: 5, day: 29),
            // Current week of Jun 1 (Mon, Wed, Fri)
            makeSession(year: 2026, month: 6, day: 1),
            makeSession(year: 2026, month: 6, day: 3),
            makeSession(year: 2026, month: 6, day: 5),
        ]
        let friday = date(year: 2026, month: 6, day: 5)
        let stats = calculator.calculate(sessions: sessions, today: friday, calendar: calendar)

        #expect(stats.current == 3)
        #expect(stats.longest == 3)
        #expect(stats.total == 9)
        #expect(stats.currentWeekCompleted == 3)
        #expect(stats.weeklyGoal == 3)
    }

    // MARK: - In-progress current week grace

    @Test
    func inProgressCurrentWeekPreservesPriorQualifyingWeeks() {
        let sessions = [
            // Week of May 18 (3 days)
            makeSession(year: 2026, month: 5, day: 18),
            makeSession(year: 2026, month: 5, day: 20),
            makeSession(year: 2026, month: 5, day: 22),
            // Week of May 25 (3 days)
            makeSession(year: 2026, month: 5, day: 25),
            makeSession(year: 2026, month: 5, day: 27),
            makeSession(year: 2026, month: 5, day: 29),
        ]

        // Monday Jun 1 (0 sessions yet in current week)
        let mondayStats = calculator.calculate(
            sessions: sessions,
            today: date(year: 2026, month: 6, day: 1),
            calendar: calendar
        )
        #expect(mondayStats.current == 2)
        #expect(mondayStats.longest == 2)
        #expect(mondayStats.currentWeekCompleted == 0)

        // Wednesday Jun 3 with 2 sessions so far (Mon, Wed)
        let partialSessions = sessions + [
            makeSession(year: 2026, month: 6, day: 1),
            makeSession(year: 2026, month: 6, day: 3),
        ]
        let wednesdayStats = calculator.calculate(
            sessions: partialSessions,
            today: referenceWednesday,
            calendar: calendar
        )
        #expect(wednesdayStats.current == 2)
        #expect(wednesdayStats.longest == 2)
        #expect(wednesdayStats.currentWeekCompleted == 2)

        // Friday Jun 5 with 3rd session reaches goal -> current becomes 3
        let completedSessions = partialSessions + [makeSession(year: 2026, month: 6, day: 5)]
        let fridayStats = calculator.calculate(
            sessions: completedSessions,
            today: date(year: 2026, month: 6, day: 5),
            calendar: calendar
        )
        #expect(fridayStats.current == 3)
        #expect(fridayStats.longest == 3)
        #expect(fridayStats.currentWeekCompleted == 3)
    }

    // MARK: - Missed week breaks current streak and preserves longest

    @Test
    func missedPriorWeekBreaksCurrentWhilePreservingLongest() {
        let sessions = [
            // Week of May 11 (3 days)
            makeSession(year: 2026, month: 5, day: 11),
            makeSession(year: 2026, month: 5, day: 13),
            makeSession(year: 2026, month: 5, day: 15),
            // Week of May 18 (3 days) -> 2-week run
            makeSession(year: 2026, month: 5, day: 18),
            makeSession(year: 2026, month: 5, day: 20),
            makeSession(year: 2026, month: 5, day: 22),
            // Week of May 25 (only 2 days -> misses goal of 3)
            makeSession(year: 2026, month: 5, day: 25),
            makeSession(year: 2026, month: 5, day: 27),
            // Current week of Jun 1 (1 day so far)
            makeSession(year: 2026, month: 6, day: 1),
        ]

        let stats = calculator.calculate(sessions: sessions, today: referenceWednesday, calendar: calendar)

        #expect(stats.current == 0)
        #expect(stats.longest == 2)
        #expect(stats.total == 9)
        #expect(stats.currentWeekCompleted == 1)
    }

    // MARK: - Duplicate sessions same day

    @Test
    func duplicateSessionsSameDayCountOnceTowardWeeklyGoal() {
        let sessions = [
            makeSession(year: 2026, month: 6, day: 1, hour: 8),
            makeSession(year: 2026, month: 6, day: 1, hour: 19),
            makeSession(year: 2026, month: 6, day: 2, hour: 9),
            makeSession(year: 2026, month: 6, day: 2, hour: 18),
        ]

        let stats = calculator.calculate(sessions: sessions, today: referenceWednesday, calendar: calendar)

        #expect(stats.current == 0)
        #expect(stats.longest == 0)
        #expect(stats.total == 4)
        #expect(stats.currentWeekCompleted == 2)
    }

    // MARK: - Exceeding weekly goal

    @Test
    func exceedingWeeklyGoalCountsWeekOnceAndTracksAllDays() {
        let sessions = [
            makeSession(year: 2026, month: 6, day: 1),
            makeSession(year: 2026, month: 6, day: 2),
            makeSession(year: 2026, month: 6, day: 3),
            makeSession(year: 2026, month: 6, day: 4),
            makeSession(year: 2026, month: 6, day: 5),
        ]

        let stats = calculator.calculate(
            sessions: sessions,
            weeklyGoal: 3,
            today: date(year: 2026, month: 6, day: 5),
            calendar: calendar
        )

        #expect(stats.current == 1)
        #expect(stats.longest == 1)
        #expect(stats.total == 5)
        #expect(stats.currentWeekCompleted == 5)
    }

    // MARK: - Custom goals & clamping

    @Test
    func customWeeklyGoalOfOneCountsAnyActiveWeekAndClampsBounds() {
        let sessions = [
            makeSession(year: 2026, month: 5, day: 25),
            makeSession(year: 2026, month: 6, day: 3),
        ]

        let goalOne = calculator.calculate(
            sessions: sessions,
            weeklyGoal: 1,
            today: referenceWednesday,
            calendar: calendar
        )
        #expect(goalOne.current == 2)
        #expect(goalOne.longest == 2)
        #expect(goalOne.weeklyGoal == 1)

        let clampedLow = calculator.calculate(
            sessions: sessions,
            weeklyGoal: 0,
            today: referenceWednesday,
            calendar: calendar
        )
        #expect(clampedLow.weeklyGoal == 1)
        #expect(clampedLow.current == 2)

        let clampedHigh = calculator.calculate(
            sessions: sessions,
            weeklyGoal: 10,
            today: referenceWednesday,
            calendar: calendar
        )
        #expect(clampedHigh.weeklyGoal == 7)
        #expect(clampedHigh.current == 0)
    }

    // MARK: - Monday–Sunday boundary

    @Test
    func sundayBelongsToPriorWeekAndMondayStartsNewWeek() {
        let sessions = [
            // Week of May 25..31: Mon, Wed, Sun
            makeSession(year: 2026, month: 5, day: 25),
            makeSession(year: 2026, month: 5, day: 27),
            makeSession(year: 2026, month: 5, day: 31),
            // Week of Jun 1..7: Mon only
            makeSession(year: 2026, month: 6, day: 1),
        ]

        let sundayStats = calculator.calculate(
            sessions: sessions.dropLast(),
            weeklyGoal: 3,
            today: date(year: 2026, month: 5, day: 31),
            calendar: calendar
        )
        #expect(sundayStats.current == 1)
        #expect(sundayStats.currentWeekCompleted == 3)

        let mondayStats = calculator.calculate(
            sessions: sessions,
            weeklyGoal: 3,
            today: date(year: 2026, month: 6, day: 1),
            calendar: calendar
        )
        #expect(mondayStats.current == 1)
        #expect(mondayStats.currentWeekCompleted == 1)
    }

    // MARK: - Future sessions

    @Test
    func futureWeekSessionsDoNotInflateCurrentStreakRelativeToToday() {
        let sessions = [
            makeSession(year: 2026, month: 6, day: 1),
            makeSession(year: 2026, month: 6, day: 3),
            makeSession(year: 2026, month: 6, day: 5),
            // Next week (future relative to Jun 3)
            makeSession(year: 2026, month: 6, day: 8),
            makeSession(year: 2026, month: 6, day: 10),
            makeSession(year: 2026, month: 6, day: 12),
        ]

        let stats = calculator.calculate(
            sessions: sessions,
            weeklyGoal: 3,
            today: referenceWednesday,
            calendar: calendar
        )

        #expect(stats.current == 1)
        #expect(stats.currentWeekCompleted == 3)
    }
}
