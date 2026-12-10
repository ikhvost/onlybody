/// Rolling time span used to aggregate working sets by muscle group.
nonisolated enum MuscleVolumePeriod: Int, CaseIterable, Identifiable, Sendable {
    case week = 7
    case month = 30

    var id: Int { rawValue }
    var days: Int { rawValue }
}
