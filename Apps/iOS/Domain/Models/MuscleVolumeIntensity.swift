/// Relative volume tier for shading a muscle region on the anatomy heatmap.
nonisolated enum MuscleVolumeIntensity: Int, Equatable, Sendable, Comparable {
    case none = 0
    case supporting = 1
    case low = 2
    case medium = 3
    case high = 4

    static func < (lhs: MuscleVolumeIntensity, rhs: MuscleVolumeIntensity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
