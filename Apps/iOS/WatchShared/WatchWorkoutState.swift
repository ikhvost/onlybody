import Foundation

/// Compact snapshot of the active workout mirrored from iPhone to Apple Watch.
nonisolated struct WatchWorkoutState: Codable, Sendable, Equatable {
    var version: Int = 1
    var revision: UInt64
    var sessionID: UUID
    var workoutName: String
    var startedAt: Date
    var activityType: HealthWorkoutActivityType
    var isComplete: Bool = false
    var allSetsCompleted: Bool = false
    var exerciseName: String
    var setID: WorkoutSetID?
    var setNumber: Int
    var totalSets: Int
    var isCurrentSetDone: Bool
    var reps: Int
    var weightKg: Double
    var showsWeight: Bool
    var weightUnit: WeightUnit
    var isTimed: Bool
    var hold: WatchHoldState = WatchHoldState()
    var restStartedAt: Date?
    var restDeadline: Date?
    var languageIdentifier: String?

    var displayLocale: Locale {
        languageIdentifier.map { Locale(identifier: $0) } ?? .autoupdatingCurrent
    }
}
