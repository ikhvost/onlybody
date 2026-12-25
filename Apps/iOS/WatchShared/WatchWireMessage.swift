import Foundation

/// Unified binary message carried over both HKWorkoutSession mirroring and WatchConnectivity.
nonisolated enum WatchWireMessage: Codable, Sendable, Equatable {
    case envelope(WatchWorkoutEnvelope)
    case command(WatchWorkoutCommand)
}
