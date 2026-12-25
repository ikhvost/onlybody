import Foundation

/// Timed hold state synchronized so Apple Watch can render exact countdowns and elapsed seconds.
nonisolated struct WatchHoldState: Codable, Sendable, Equatable {
    var phase: WatchHoldPhase = .idle
    var targetSeconds: Int = 0
    var holdStartDate: Date?
    var setID: WorkoutSetID?
}
