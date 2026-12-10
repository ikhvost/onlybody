import Foundation

/// Current Apple Health workout write permission state.
nonisolated enum HealthWorkoutAuthorization: Sendable, Equatable {
    case unavailable
    case notDetermined
    case denied
    case authorized
}
