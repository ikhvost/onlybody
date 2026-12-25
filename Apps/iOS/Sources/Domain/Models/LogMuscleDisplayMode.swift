/// Top-level visualization mode for the Log muscle anatomy card.
nonisolated enum LogMuscleDisplayMode: String, Equatable, Hashable, Sendable, CaseIterable, Identifiable {
    case volume
    case freshness

    var id: String { rawValue }
}
