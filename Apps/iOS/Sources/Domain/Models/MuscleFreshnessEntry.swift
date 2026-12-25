import Foundation

/// Derived recovery snapshot for a single muscle group; never persisted.
nonisolated struct MuscleFreshnessEntry: Identifiable, Equatable, Sendable {
    let muscle: MuscleGroup
    let status: MuscleFreshnessStatus
    let lastPrimaryDate: Date?
    let hoursSincePrimary: Int?

    var id: String { muscle.rawValue }
}
