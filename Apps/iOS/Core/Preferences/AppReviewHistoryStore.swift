import Foundation

/// Stores review prompt throttling history in local defaults, isolated by namespace during UI tests.
@MainActor
struct AppReviewHistoryStore {
    private let defaults: UserDefaults
    private let lastRequestedAtKey: String
    private let lastRequestedVersionKey: String
    private let completedSessionsSinceLastRequestKey: String

    init(defaults: UserDefaults = .standard, namespace: String? = nil) {
        self.defaults = defaults
        lastRequestedAtKey = namespace.map { "\($0).reviewLastRequestedAt" } ?? "reviewLastRequestedAt"
        lastRequestedVersionKey = namespace.map { "\($0).reviewLastRequestedVersion" } ?? "reviewLastRequestedVersion"
        completedSessionsSinceLastRequestKey = namespace.map { "\($0).reviewSessionsSinceLastRequest" }
            ?? "reviewSessionsSinceLastRequest"
    }

    func load() -> AppReviewHistory {
        AppReviewHistory(
            lastRequestedAt: defaults.object(forKey: lastRequestedAtKey) as? Date,
            lastRequestedVersion: defaults.string(forKey: lastRequestedVersionKey),
            completedSessionsSinceLastRequest: max(0, defaults.integer(forKey: completedSessionsSinceLastRequestKey))
        )
    }

    func save(_ history: AppReviewHistory) {
        if let lastRequestedAt = history.lastRequestedAt {
            defaults.set(lastRequestedAt, forKey: lastRequestedAtKey)
        } else {
            defaults.removeObject(forKey: lastRequestedAtKey)
        }

        if let lastRequestedVersion = history.lastRequestedVersion {
            defaults.set(lastRequestedVersion, forKey: lastRequestedVersionKey)
        } else {
            defaults.removeObject(forKey: lastRequestedVersionKey)
        }

        defaults.set(max(0, history.completedSessionsSinceLastRequest), forKey: completedSessionsSinceLastRequestKey)
    }
}
