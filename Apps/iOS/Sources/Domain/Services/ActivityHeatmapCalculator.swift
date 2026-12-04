import Foundation

/// Builds a Monday-anchored 7-row activity calendar grid across the trailing `weeks` span.
nonisolated struct ActivityHeatmapCalculator: Sendable {
    func calculate(
        sessions: [SessionSnapshot],
        weeks: Int = 20,
        today: Date = .now,
        calendar: Calendar = .current
    ) -> ActivityHeatmap {
        let weekCount = max(1, weeks)
        let todayStart = calendar.startOfDay(for: today)
        let weekday = calendar.component(.weekday, from: todayStart)
        let daysSinceMonday = weekday >= 2 ? weekday - 2 : 6
        let currentMonday = calendar.date(byAdding: .day, value: -daysSinceMonday, to: todayStart) ?? todayStart
        let startMonday = calendar.date(byAdding: .day, value: -((weekCount - 1) * 7), to: currentMonday) ?? currentMonday

        var grouped: [Date: [SessionSnapshot]] = [:]
        for session in sessions {
            grouped[calendar.startOfDay(for: session.date), default: []].append(session)
        }

        let todayRow = (weekday + 5) % 7
        let todayColumn = weekCount - 1

        var rows = Array(repeating: [ActivityHeatmapDay](), count: 7)
        for rowIndex in 0..<7 {
            rows[rowIndex].reserveCapacity(weekCount)
            for colIndex in 0..<weekCount {
                let offsetDays = colIndex * 7 + rowIndex
                let date = calendar.date(byAdding: .day, value: offsetDays, to: startMonday) ?? startMonday
                let daySessions = grouped[date] ?? []
                let names = orderedUniqueNames(from: daySessions)
                let duration = daySessions.reduce(0) { $0 + max(0, $1.durationSeconds) }
                let day = ActivityHeatmapDay(
                    date: date,
                    isToday: calendar.isDate(date, inSameDayAs: todayStart),
                    isFuture: date > todayStart,
                    sessionCount: daySessions.count,
                    workoutNames: names,
                    totalDurationSeconds: duration
                )
                rows[rowIndex].append(day)
            }
        }

        return ActivityHeatmap(weeks: weekCount, rows: rows, todayRow: todayRow, todayColumn: todayColumn)
    }

    private func orderedUniqueNames(from sessions: [SessionSnapshot]) -> [String] {
        var seen: Set<String> = []
        var result: [String] = []
        for session in sessions.sorted(by: { $0.date < $1.date }) {
            let trimmed = session.workoutName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(trimmed).inserted else { continue }
            result.append(trimmed)
        }
        return result
    }
}
