#if DEBUG
import Foundation

@MainActor
final class PreviewWatchWorkoutSyncClient: WatchWorkoutSyncClient {
    var isWatchSessionActive: Bool { false }

    func setCommandHandler(_ handler: (@MainActor (WatchWorkoutCommand) -> Void)?) {}
    func requestWatchWorkoutLaunch(activityType: HealthWorkoutActivityType) {}
    func publish(_ envelope: WatchWorkoutEnvelope) {}
}
#endif
