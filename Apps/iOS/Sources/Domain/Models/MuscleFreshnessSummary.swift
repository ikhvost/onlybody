/// Derived muscle recovery overview across all muscle groups; never persisted.
nonisolated struct MuscleFreshnessSummary: Equatable, Sendable {
    let entries: [MuscleFreshnessEntry]

    var trainedEntries: [MuscleFreshnessEntry] {
        entries.filter { $0.status != .untrained }
    }

    var readyEntries: [MuscleFreshnessEntry] {
        entries.filter { $0.status == .ready }
    }

    var recoveringEntries: [MuscleFreshnessEntry] {
        entries.filter { $0.status == .recovering }
    }

    var fatiguedEntries: [MuscleFreshnessEntry] {
        entries.filter { $0.status == .fatigued }
    }

    var untrainedEntries: [MuscleFreshnessEntry] {
        entries.filter { $0.status == .untrained }
    }

    var hasTrainedMuscles: Bool {
        entries.contains { $0.status != .untrained }
    }

    func status(for muscle: MuscleGroup) -> MuscleFreshnessStatus {
        entry(for: muscle)?.status ?? .untrained
    }

    func entry(for muscle: MuscleGroup) -> MuscleFreshnessEntry? {
        entries.first { $0.muscle == muscle }
    }

    static let empty = MuscleFreshnessSummary(
        entries: MuscleGroup.allCases
            .sorted { $0.rawValue < $1.rawValue }
            .map { muscle in
                MuscleFreshnessEntry(
                    muscle: muscle,
                    status: .untrained,
                    lastPrimaryDate: nil,
                    lastPrimarySets: 0,
                    lastPrimaryWorkoutName: nil,
                    lastSecondaryDate: nil,
                    hoursSincePrimary: nil,
                    hoursSinceSecondary: nil
                )
            }
    )
}
