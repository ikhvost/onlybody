import Foundation

/// Optional system adapters and product configuration injected into `ActiveWorkoutViewModel`.
struct ActiveWorkoutIntegrations {
    var exercises: (any ExerciseRepository)?
    var restAlerts: WorkoutRestAlerts?
    var liveActivity: (any WorkoutLiveActivity)?
    var watchSync: (any WatchWorkoutSyncClient)?
    var activeWorkouts: (any ActiveWorkoutRepository)?
    var healthWorkouts: (any HealthWorkoutClient)?
    var healthActivityType: HealthWorkoutActivityType = .functionalStrengthTraining
    var smartVariants: (any SmartDailyVariantRepository)?
    var smartEquipmentMode: SmartEquipmentMode = .confirmed
    var productBrand: ProductBrand = .onlyBody
    var productDisplayName: String = "OnlyBody"
    var alwaysShowsWeight: Bool = false
}
