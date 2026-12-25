import Foundation

/// Product-specific identity and HealthKit activity mapping for the shared Apple Watch app.
nonisolated struct WatchAppConfiguration: Sendable {
    let displayName: String
    let healthActivityType: HealthWorkoutActivityType

    static let onlyBody = WatchAppConfiguration(
        displayName: "OnlyBody",
        healthActivityType: .functionalStrengthTraining
    )

    static let onlyWeights = WatchAppConfiguration(
        displayName: "OnlyWeights",
        healthActivityType: .traditionalStrengthTraining
    )

    static var current: WatchAppConfiguration {
        #if ONLYWEIGHTS
        .onlyWeights
        #else
        .onlyBody
        #endif
    }
}
