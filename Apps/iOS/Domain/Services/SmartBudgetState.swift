/// A partial duration search. The last rest is excluded until another exercise follows it.
nonisolated struct SmartBudgetState: Sendable {
    var movements: [GeneratedMovement] = []
    var seconds = 0
    var preferenceCost = 0
    var mainCount = 0
    var patternMask = 0

    func key(maxMainCap: Int) -> SmartBudgetKey {
        SmartBudgetKey(
            seconds: seconds,
            exerciseCount: movements.count,
            mainCount: min(mainCount, maxMainCap),
            finalRestSeconds: movements.last?.restSeconds ?? 0,
            patternMask: patternMask
        )
    }
}
