import Foundation

/// Bounded cooperative synchronization helpers for deterministic async tests without real-time sleeps.
@MainActor
enum TestSync {
    /// Repeatedly yields until `condition` becomes true or `iterations` is exhausted.
    static func waitUntil(iterations: Int = 1_000, condition: @MainActor () -> Bool) async -> Bool {
        for _ in 0..<iterations {
            if condition() { return true }
            await Task.yield()
        }
        return condition()
    }

    /// Yields a small bounded number of times when confirming an async side effect did not occur.
    static func settle(iterations: Int = 20) async {
        for _ in 0..<iterations {
            await Task.yield()
        }
    }
}
