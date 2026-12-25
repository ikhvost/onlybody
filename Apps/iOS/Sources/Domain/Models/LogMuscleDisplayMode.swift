/// Display mode for the Log muscle anatomy card.
nonisolated enum LogMuscleDisplayMode: String, Equatable, Hashable, Sendable, CaseIterable, Identifiable {
    case volumeWeek = "7"
    case volumeMonth = "30"
    case freshness

    var id: String { rawValue }

    var volumePeriod: MuscleVolumePeriod? {
        switch self {
        case .volumeWeek: .week
        case .volumeMonth: .month
        case .freshness: nil
        }
    }
}
