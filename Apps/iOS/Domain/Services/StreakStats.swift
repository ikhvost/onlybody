import Foundation

nonisolated struct StreakStats: Equatable, Sendable {
    let current: Int
    let longest: Int
    let total: Int
    let currentWeekCompleted: Int
    let weeklyGoal: Int

    init(
        current: Int,
        longest: Int,
        total: Int,
        currentWeekCompleted: Int = 0,
        weeklyGoal: Int = StreakCalculator.defaultWeeklyGoal
    ) {
        self.current = current
        self.longest = longest
        self.total = total
        self.currentWeekCompleted = currentWeekCompleted
        self.weeklyGoal = weeklyGoal
    }
}
