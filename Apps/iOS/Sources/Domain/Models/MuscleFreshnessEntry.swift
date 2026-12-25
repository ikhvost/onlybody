import Foundation

/// Derived recovery snapshot for a single muscle group; never persisted.
nonisolated struct MuscleFreshnessEntry: Identifiable, Equatable, Sendable {
    let muscle: MuscleGroup
    let status: MuscleFreshnessStatus
    let lastPrimaryDate: Date?
    let lastPrimarySets: Int
    let lastPrimaryWorkoutName: String?
    let lastSecondaryDate: Date?
    let hoursSincePrimary: Int?
    let hoursSinceSecondary: Int?

    var id: String { muscle.rawValue }

    var hasMoreRecentSecondary: Bool {
        guard let lastSecondaryDate else { return false }
        guard let lastPrimaryDate else { return true }
        return lastSecondaryDate > lastPrimaryDate
    }
}
