import Foundation

/// Outcome of toggling a set's completion state inside `ActiveWorkoutSessionState`.
enum ActiveWorkoutToggleOutcome {
    case ignored
    case completedAll
    case completedStartRest(seconds: Int)
    case uncheckedCancelRest
    case unchecked
}
