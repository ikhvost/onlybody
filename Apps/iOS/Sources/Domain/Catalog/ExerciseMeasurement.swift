import Foundation

/// Defines whether an exercise's target and set values represent repetitions or hold seconds.
nonisolated enum ExerciseMeasurement: String, Codable, Sendable {
    case reps
    case seconds

    static let defaultReps = 12
    static let defaultHoldSeconds = 30

    static let timedExercises: Set<String> = [
        "Plank",
        "Side Plank",
        "Hollow Body Hold",
        "Wall Sit",
        "Short-Lever Copenhagen Plank",
        "Knee Side Plank",
        "Kneeling Plank",
        "Reverse Plank",
        "Wall Handstand Hold",
        "Flexed-Arm Hang",
        "Dead Hang",
        "Active Hang",
        "Towel Hang",
        "Dumbbell Farmer Carry",
        "Dumbbell Suitcase Carry",
    ]

    static func forExercise(_ name: String) -> ExerciseMeasurement {
        timedExercises.contains(name) ? .seconds : .reps
    }

    static func isTimed(_ name: String) -> Bool {
        timedExercises.contains(name)
    }

    var defaultTarget: Int {
        self == .seconds ? Self.defaultHoldSeconds : Self.defaultReps
    }
}
