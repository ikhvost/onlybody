/// Shared automatic-planning limits. Stored durations remain readable even when no longer offered.
nonisolated struct SmartDurationPolicy: Sendable {
    let availableMinutes = [30, 45, 60, 90]

    func targetSeconds(minutes: Int) -> Int {
        max(0, min(minutes, 120)) * 60
    }

    func maximumSeconds(minutes: Int) -> Int {
        let target = targetSeconds(minutes: minutes)
        return target > 0 ? target + 5 * 60 : 0
    }

    func minimumCompleteSeconds(minutes: Int) -> Int {
        targetSeconds(minutes: minutes) * 9 / 10
    }

    func maximumExercises(minutes: Int) -> Int {
        switch minutes {
        case ...0: 0
        case 1...15: 3
        case 16...30: 5
        case 31...45: 6
        case 46...60: 7
        default: 9
        }
    }
}
