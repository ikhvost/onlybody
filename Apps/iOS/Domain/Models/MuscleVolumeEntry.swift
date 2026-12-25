/// Aggregated working sets and relative intensity for one muscle group.
nonisolated struct MuscleVolumeEntry: Identifiable, Equatable, Sendable {
    let muscle: MuscleGroup
    let primarySets: Int
    let secondarySets: Int
    let intensity: MuscleVolumeIntensity

    var id: String { muscle.rawValue }
}
