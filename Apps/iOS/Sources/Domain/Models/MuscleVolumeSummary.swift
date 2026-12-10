/// Derived muscle volume distribution across a rolling day window; never persisted.
nonisolated struct MuscleVolumeSummary: Equatable, Sendable {
    let period: MuscleVolumePeriod
    let sessionCount: Int
    let totalSets: Int
    let maxPrimarySets: Int
    let entries: [MuscleVolumeEntry]

    var primaryEntries: [MuscleVolumeEntry] {
        entries.filter { $0.primarySets > 0 }
    }

    var supportingOnlyEntries: [MuscleVolumeEntry] {
        entries.filter { $0.primarySets == 0 && $0.secondarySets > 0 }
    }

    var hasActivity: Bool {
        totalSets > 0 && !entries.isEmpty
    }

    func intensity(for muscle: MuscleGroup) -> MuscleVolumeIntensity {
        entry(for: muscle)?.intensity ?? .none
    }

    func entry(for muscle: MuscleGroup) -> MuscleVolumeEntry? {
        entries.first { $0.muscle == muscle }
    }

    static func empty(period: MuscleVolumePeriod) -> MuscleVolumeSummary {
        MuscleVolumeSummary(period: period, sessionCount: 0, totalSets: 0, maxPrimarySets: 0, entries: [])
    }
}
