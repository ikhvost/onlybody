import Foundation

/// Legacy explicit exclusions retained when older Smart settings are opened.
nonisolated enum ExerciseLoad: String, Codable, CaseIterable, Identifiable, Sendable {
    case jumping, palmSupport, kneeSupport, overhead, standing
    var id: String { rawValue }
    func label(locale: Locale) -> String {
        switch self {
        case .jumping: locale.string(.smartLoadJumping)
        case .palmSupport: locale.string(.smartLoadPalms)
        case .kneeSupport: locale.string(.smartLoadKnees)
        case .overhead: locale.string(.smartLoadOverhead)
        case .standing: locale.string(.smartLoadStanding)
        }
    }
}
