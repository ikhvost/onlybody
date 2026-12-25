import Foundation

/// Minimal haptic feedback abstraction for wrist cues.
@MainActor
protocol WatchHaptics {
    func playClick()
    func playSuccess()
    func playRestFinished()
    func playHoldStarted()
    func playHoldTargetReached()
}
