/// Only states with the same remaining time, exercise capacity, role cap, and pattern coverage can replace each other.
nonisolated struct SmartBudgetKey: Hashable, Comparable, Sendable {
    let seconds: Int
    let exerciseCount: Int
    let mainCount: Int
    let finalRestSeconds: Int
    let patternMask: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.seconds, lhs.exerciseCount, lhs.mainCount, lhs.finalRestSeconds, lhs.patternMask)
            < (rhs.seconds, rhs.exerciseCount, rhs.mainCount, rhs.finalRestSeconds, rhs.patternMask)
    }
}
