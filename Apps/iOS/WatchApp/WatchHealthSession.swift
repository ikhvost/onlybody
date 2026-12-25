import Foundation

/// Abstraction over the watchOS workout session for live telemetry and companion mirroring.
@MainActor
protocol WatchHealthSession: AnyObject {
    var isRunning: Bool { get }
    var heartRateBPM: Double? { get }
    var activeEnergyKcal: Double? { get }
    var onMetricsChanged: (@MainActor (Double?, Double?) -> Void)? { get set }
    var onDataReceived: (@MainActor (Data) -> Void)? { get set }
    var onSessionStateChanged: (@MainActor (Bool) -> Void)? { get set }

    func startIfAuthorized(activityType: HealthWorkoutActivityType) async -> Bool
    func send(_ data: Data) async -> Bool
    func finish(sessionID: UUID, workoutName: String) async -> Bool
    func discard() async
}
