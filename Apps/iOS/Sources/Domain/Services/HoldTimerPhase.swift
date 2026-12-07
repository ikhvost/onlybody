import Foundation

/// Phases of an active isometric hold stopwatch.
nonisolated enum HoldTimerPhase: Equatable, Sendable {
    case idle
    case preparing(remainingSeconds: Int)
    case holding(elapsedSeconds: Int)
}
