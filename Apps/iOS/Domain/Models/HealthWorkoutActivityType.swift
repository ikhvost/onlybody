import Foundation

/// Supported Apple Health strength workout types mapped per product at the app boundary.
nonisolated enum HealthWorkoutActivityType: String, Sendable, Equatable, Codable {
    case functionalStrengthTraining
    case traditionalStrengthTraining
}
