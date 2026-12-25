import Foundation

/// Encodes and decodes watch wire payloads for binary mirroring and WCSession dictionaries.
nonisolated struct WatchWireCodec: Sendable {
    static let payloadKey = "watchWirePayload"

    enum CodecError: Error, Sendable {
        case missingPayload
    }

    func encode(_ message: WatchWireMessage) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        return try encoder.encode(message)
    }

    func decode(_ data: Data) throws -> WatchWireMessage {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        return try decoder.decode(WatchWireMessage.self, from: data)
    }

    func encodeDictionary(_ message: WatchWireMessage) throws -> [String: Any] {
        [Self.payloadKey: try encode(message)]
    }

    func decodeDictionary(_ dictionary: [String: Any]) throws -> WatchWireMessage {
        guard let data = dictionary[Self.payloadKey] as? Data else {
            throw CodecError.missingPayload
        }
        return try decode(data)
    }
}
