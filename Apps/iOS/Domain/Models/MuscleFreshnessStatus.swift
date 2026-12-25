/// Recovery status tier for a muscle group based on elapsed hours since last primary load.
nonisolated enum MuscleFreshnessStatus: Int, Equatable, Sendable, Comparable {
    case untrained = 0
    case ready = 1
    case recovering = 2
    case fatigued = 3

    static func < (lhs: MuscleFreshnessStatus, rhs: MuscleFreshnessStatus) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
