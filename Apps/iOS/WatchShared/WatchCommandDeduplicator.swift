import Foundation

/// Bounded FIFO set preventing replayed watch commands from executing twice.
nonisolated struct WatchCommandDeduplicator: Sendable {
    static let defaultCapacity = 256

    private let capacity: Int
    private var orderedIDs: [UUID] = []
    private var seenIDs: Set<UUID> = []

    init(capacity: Int = defaultCapacity) {
        self.capacity = max(1, capacity)
    }

    mutating func markIfNew(_ id: UUID) -> Bool {
        if seenIDs.contains(id) {
            return false
        }
        seenIDs.insert(id)
        orderedIDs.append(id)
        if orderedIDs.count > capacity {
            let evicted = orderedIDs.removeFirst()
            seenIDs.remove(evicted)
        }
        return true
    }
}
