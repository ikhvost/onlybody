import Foundation

/// Immutable product choices assembled at the application boundary.
nonisolated struct AppConfiguration: Sendable {
    let brand: ProductBrand
    let displayName: String
    var alwaysShowsWeight = false
    let workoutFallback: WorkoutFallbackPolicy
    let appStoreReviewURL: URL?
    var smartEquipmentMode: SmartEquipmentMode = .confirmed
    let healthActivityType: HealthWorkoutActivityType

    static let onlyBody = AppConfiguration(
        brand: .onlyBody,
        displayName: "OnlyBody",
        workoutFallback: .bodyweight,
        appStoreReviewURL: URL(string: "https://apps.apple.com/app/id6827692702?action=write-review"),
        healthActivityType: .functionalStrengthTraining
    )
    static let onlyWeights = AppConfiguration(
        brand: .onlyWeights,
        displayName: "OnlyWeights",
        alwaysShowsWeight: true,
        workoutFallback: .matchingCatalog,
        appStoreReviewURL: URL(string: "https://apps.apple.com/app/id6827693301?action=write-review"),
        smartEquipmentMode: .standardGym,
        healthActivityType: .traditionalStrengthTraining
    )

    static var current: AppConfiguration {
        #if ONLYWEIGHTS
        .onlyWeights
        #else
        .onlyBody
        #endif
    }
}
