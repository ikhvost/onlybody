import Foundation

/// System boundary synchronizing the active workout between iPhone and Apple Watch.
@MainActor
protocol WatchWorkoutSyncClient: AnyObject {
    var isWatchSessionActive: Bool { get }
    func setCommandHandler(_ handler: (@MainActor (WatchWorkoutCommand) -> Void)?)
    func requestWatchWorkoutLaunch(activityType: HealthWorkoutActivityType)
    func publish(_ envelope: WatchWorkoutEnvelope)
}
