import Foundation

/// Abstraction over WatchConnectivity for fallback command transport and context snapshots.
@MainActor
protocol WatchConnectivityBridge: AnyObject {
    var onDataReceived: (@MainActor (Data) -> Void)? { get set }

    func activate()
    func send(_ data: Data, guaranteed: Bool)
}
