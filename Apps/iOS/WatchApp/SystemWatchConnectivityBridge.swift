import Foundation
import OSLog
import WatchConnectivity

/// Watch-side WCSession wrapper delivering messages and application context updates.
@MainActor
final class SystemWatchConnectivityBridge: NSObject, WatchConnectivityBridge {
    private let logger = Logger(subsystem: "WatchSync", category: "WCSession")
    var onDataReceived: (@MainActor (Data) -> Void)?

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func send(_ data: Data, guaranteed: Bool) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }

        let payload: [String: Any] = [WatchWireCodec.payloadKey: data]
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil) { [logger] error in
                logger.notice("Watch sendMessage failed: \(error.localizedDescription)")
                if guaranteed {
                    session.transferUserInfo(payload)
                }
            }
        } else if guaranteed {
            session.transferUserInfo(payload)
        }
    }

    private func deliver(dictionary: [String: Any]) {
        guard let data = dictionary[WatchWireCodec.payloadKey] as? Data else { return }
        onDataReceived?(data)
    }
}

extension SystemWatchConnectivityBridge: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: (any Error)?
    ) {
        let data = session.receivedApplicationContext[WatchWireCodec.payloadKey] as? Data
        let errorText = error?.localizedDescription
        Task { @MainActor [weak self] in
            if let errorText {
                self?.logger.notice("Watch WCSession activation failed: \(errorText)")
            }
            if activationState == .activated, let data {
                self?.onDataReceived?(data)
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let data = applicationContext[WatchWireCodec.payloadKey] as? Data
        Task { @MainActor [weak self] in
            if let data {
                self?.onDataReceived?(data)
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        let data = message[WatchWireCodec.payloadKey] as? Data
        Task { @MainActor [weak self] in
            if let data {
                self?.onDataReceived?(data)
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        let data = userInfo[WatchWireCodec.payloadKey] as? Data
        Task { @MainActor [weak self] in
            if let data {
                self?.onDataReceived?(data)
            }
        }
    }
}
