import WatchKit

/// System haptic cues delivered through the watchOS device.
@MainActor
struct SystemWatchHaptics: WatchHaptics {
    func playClick() {
        WKInterfaceDevice.current().play(.click)
    }

    func playSuccess() {
        WKInterfaceDevice.current().play(.success)
    }

    func playRestFinished() {
        WKInterfaceDevice.current().play(.notification)
    }

    func playHoldStarted() {
        WKInterfaceDevice.current().play(.start)
    }

    func playHoldTargetReached() {
        WKInterfaceDevice.current().play(.success)
    }
}
