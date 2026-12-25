import Foundation
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
final class MockWatchWorkoutSyncClient: WatchWorkoutSyncClient {
    var isWatchSessionActive = false
    private(set) var launchedActivityTypes: [HealthWorkoutActivityType] = []
    private(set) var publishedEnvelopes: [WatchWorkoutEnvelope] = []
    private(set) var hasCommandHandler = false
    private var commandHandler: (@MainActor (WatchWorkoutCommand) -> Void)?

    func setCommandHandler(_ handler: (@MainActor (WatchWorkoutCommand) -> Void)?) {
        commandHandler = handler
        hasCommandHandler = handler != nil
    }

    func requestWatchWorkoutLaunch(activityType: HealthWorkoutActivityType) {
        launchedActivityTypes.append(activityType)
    }

    func publish(_ envelope: WatchWorkoutEnvelope) {
        publishedEnvelopes.append(envelope)
    }

    func simulateCommand(_ command: WatchWorkoutCommand) {
        commandHandler?(command)
    }
}
