import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct StreakCalendarTests {
    @Test func mondaySundayWeeksAcrossDSTAndDuplicateSessions() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Warsaw"))

        // Europe/Warsaw springs forward on Sunday 2026-03-29.
        // Week 1 (Mar 23..29): Mon 23, Wed 25, DST Sun 29.
        // Week 2 (Mar 30..Apr 5): Mon 30, Wed Apr 1, Fri Apr 3 (with duplicate session).
        let sessionDays: [(Int, Int, Int)] = [
            (3, 23, 12), (3, 25, 12), (3, 29, 12),
            (3, 30, 12), (4, 1, 12), (4, 3, 9), (4, 3, 18)
        ]
        let dates = try sessionDays.map { month, day, hour in
            try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour)))
        }
        let sessions = dates.map { SessionSnapshot(date: $0) }

        let fridayApr3 = try #require(calendar.date(from: DateComponents(year: 2026, month: 4, day: 3, hour: 20)))
        let onTarget = StreakCalculator().calculate(sessions: sessions, weeklyGoal: 3, today: fridayApr3, calendar: calendar)
        #expect(onTarget.current == 2)
        #expect(onTarget.longest == 2)
        #expect(onTarget.total == 7)
        #expect(onTarget.currentWeekCompleted == 3)

        // Monday Apr 6 (new week in progress): 2-week streak preserved.
        let mondayApr6 = try #require(calendar.date(from: DateComponents(year: 2026, month: 4, day: 6, hour: 10)))
        let nextWeekInProgress = StreakCalculator().calculate(sessions: sessions, weeklyGoal: 3, today: mondayApr6, calendar: calendar)
        #expect(nextWeekInProgress.current == 2)
        #expect(nextWeekInProgress.currentWeekCompleted == 0)

        // Monday Apr 13 (Apr 6..12 missed): current resets to 0, longest remains 2.
        let mondayApr13 = try #require(calendar.date(from: DateComponents(year: 2026, month: 4, day: 13, hour: 10)))
        let afterMissedWeek = StreakCalculator().calculate(sessions: sessions, weeklyGoal: 3, today: mondayApr13, calendar: calendar)
        #expect(afterMissedWeek.current == 0)
        #expect(afterMissedWeek.longest == 2)
    }
}
