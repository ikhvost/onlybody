/// Only states with the same remaining time and exercise capacity can replace each other.
nonisolated struct SmartBudgetKey: Hashable, Comparable, Sendable {
    let seconds: Int
    let exerciseCount: Int
    let finalRestSeconds: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.seconds, lhs.exerciseCount, lhs.finalRestSeconds) < (rhs.seconds, rhs.exerciseCount, rhs.finalRestSeconds)
    }
}
