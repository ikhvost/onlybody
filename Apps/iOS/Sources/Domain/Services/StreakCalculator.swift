import Foundation

nonisolated struct StreakCalculator: Sendable {
    static let defaultWeeklyGoal = 3
    static let weeklyGoalRange = 1...7

    static func clampedWeeklyGoal(_ goal: Int) -> Int {
        min(max(goal, weeklyGoalRange.lowerBound), weeklyGoalRange.upperBound)
    }

    func calculate(
        sessions: [SessionSnapshot],
        weeklyGoal: Int = StreakCalculator.defaultWeeklyGoal,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> StreakStats {
        let goal = Self.clampedWeeklyGoal(weeklyGoal)
        let total = sessions.count

        guard !sessions.isEmpty else {
            return StreakStats(current: 0, longest: 0, total: 0, currentWeekCompleted: 0, weeklyGoal: goal)
        }

        var uniqueDays: Set<Date> = []
        for session in sessions {
            uniqueDays.insert(calendar.startOfDay(for: session.date))
        }

        var daysPerWeek: [Date: Int] = [:]
        for day in uniqueDays {
            let weekStart = startOfMondayWeek(for: day, calendar: calendar)
            daysPerWeek[weekStart, default: 0] += 1
        }

        let currentWeekStart = startOfMondayWeek(for: today, calendar: calendar)
        let currentWeekCompleted = daysPerWeek[currentWeekStart, default: 0]

        let qualifyingWeeks = daysPerWeek
            .filter { $0.value >= goal }
            .map(\.key)
            .sorted()
        let qualifyingWeekSet = Set(qualifyingWeeks)

        var current = 0
        var cursor: Date
        if qualifyingWeekSet.contains(currentWeekStart) {
            cursor = currentWeekStart
        } else {
            cursor = previousMondayWeek(before: currentWeekStart, calendar: calendar)
        }

        while qualifyingWeekSet.contains(cursor) {
            current += 1
            let previous = previousMondayWeek(before: cursor, calendar: calendar)
            guard previous < cursor else { break }
            cursor = previous
        }

        var longest = 0
        if !qualifyingWeeks.isEmpty {
            var run = 1
            var prev = qualifyingWeeks[0]
            for i in 1..<qualifyingWeeks.count {
                let week = qualifyingWeeks[i]
                if let expectedNext = calendar.date(byAdding: .day, value: 7, to: prev),
                   calendar.isDate(week, inSameDayAs: expectedNext) {
                    run += 1
                } else {
                    longest = max(longest, run)
                    run = 1
                }
                prev = week
            }
            longest = max(longest, run)
        }

        return StreakStats(
            current: current,
            longest: longest,
            total: total,
            currentWeekCompleted: currentWeekCompleted,
            weeklyGoal: goal
        )
    }

    private func startOfMondayWeek(for date: Date, calendar: Calendar) -> Date {
        let dayStart = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: dayStart)
        let daysSinceMonday = weekday >= 2 ? weekday - 2 : 6
        let monday = calendar.date(byAdding: .day, value: -daysSinceMonday, to: dayStart) ?? dayStart
        return calendar.startOfDay(for: monday)
    }

    private func previousMondayWeek(before weekStart: Date, calendar: Calendar) -> Date {
        let previous = calendar.date(byAdding: .day, value: -7, to: weekStart) ?? weekStart
        return calendar.startOfDay(for: previous)
    }
}
