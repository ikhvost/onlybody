import Foundation

/// Voluntary movement exclusions, not a diagnosis or a claim of clinical suitability.
nonisolated enum SmartBodyRegion: String, Codable, CaseIterable, Sendable {
    case foot, knee, hip, back, shoulder, elbow, wrist
    func label(locale: Locale) -> String {
        switch self {
        case .foot: locale.string(.smartFoot)
        case .knee: locale.string(.smartKnee)
        case .hip: locale.string(.smartHip)
        case .back: locale.string(.smartBack)
        case .shoulder: locale.string(.smartShoulder)
        case .elbow: locale.string(.smartElbow)
        case .wrist: locale.string(.smartWrist)
        }
    }

    func exclusionSummary(locale: Locale) -> String {
        switch self {
        case .foot: locale.string(.smartFootExclusions)
        case .knee: locale.string(.smartKneeExclusions)
        case .hip: locale.string(.smartHipExclusions)
        case .back: locale.string(.smartBackExclusions)
        case .shoulder: locale.string(.smartShoulderExclusions)
        case .elbow: locale.string(.smartElbowExclusions)
        case .wrist: locale.string(.smartWristExclusions)
        }
    }
}
