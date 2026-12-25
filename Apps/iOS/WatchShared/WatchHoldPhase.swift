import Foundation

/// Active hold timer phase mirrored between iPhone and Apple Watch.
nonisolated enum WatchHoldPhase: String, Codable, Sendable, Equatable {
    case idle
    case preparing
    case holding
}
