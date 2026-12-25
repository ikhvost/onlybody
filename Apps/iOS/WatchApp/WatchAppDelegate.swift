import Foundation
import HealthKit
import WatchKit

/// Receives workout launch requests triggered by the companion iPhone app.
final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    var onWorkoutConfiguration: (@MainActor (HKWorkoutConfiguration) -> Void)?

    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        let handler = onWorkoutConfiguration
        Task { @MainActor in
            handler?(workoutConfiguration)
        }
    }
}
