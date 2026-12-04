import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct ActivityHeatmapCalculatorTests {
    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return cal
    }

    @Test func buildsMondayAnchoredGridWithActiveDayAggregations() throws {
        let cal = calendar
        let wednesday = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 12)))
        let monday = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 9)))
        let earlier = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 18)))
        let outOfWindow = try #require(cal.date(byAdding: .day, value: -100, to: wednesday))

        let sessions = [
            SessionSnapshot(date: monday, durationSeconds: 600, workoutName: "Push"),
            SessionSnapshot(date: earlier, durationSeconds: 900, workoutName: "Core"),
            SessionSnapshot(date: wednesday, durationSeconds: 1200, workoutName: "Pull"),
            SessionSnapshot(date: outOfWindow, durationSeconds: 500, workoutName: "Old")
        ]

        let heatmap = ActivityHeatmapCalculator().calculate(sessions: sessions, weeks: 12, today: wednesday, calendar: cal)
        #expect(heatmap.rows.count == 7)
        #expect(heatmap.rows.allSatisfy { $0.count == 12 })
        #expect(heatmap.todayColumn == 11)
        #expect(heatmap.todayRow == 2)
        #expect(heatmap.activeDays == 2)

        let mondayCell = heatmap.rows[0][11]
        #expect(mondayCell.sessionCount == 2)
        #expect(mondayCell.workoutNames == ["Push", "Core"])
        #expect(mondayCell.totalDurationSeconds == 1500)

        let todayCell = try #require(heatmap.todayDay)
        #expect(todayCell.isToday)
        #expect(todayCell.workoutNames == ["Pull"])
        #expect(heatmap.rows[6][11].isFuture)
    }

    @Test func twentyWeekGridMatchesLogHeatmapDimensions() throws {
        let cal = calendar
        let today = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 18)))
        let heatmap = ActivityHeatmapCalculator().calculate(
            sessions: [SessionSnapshot(date: today, durationSeconds: 300, workoutName: "Today")],
            weeks: 20,
            today: today,
            calendar: cal
        )
        #expect(heatmap.grid.count == 7)
        #expect(heatmap.grid.allSatisfy { $0.count == 20 })
        #expect(heatmap.grid[heatmap.todayRow][19])
    }
}
