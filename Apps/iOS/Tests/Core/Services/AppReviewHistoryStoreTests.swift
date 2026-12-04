import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct AppReviewHistoryStoreTests {
    @Test func loadsDefaultsRoundTripsSavesClearsNilAndIsolatesNamespaces() throws {
        let suiteName = "AppReviewHistoryStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = AppReviewHistoryStore(defaults: defaults)
        #expect(store.load() == AppReviewHistory())

        let recordedDate = Date(timeIntervalSince1970: 1_700_000_000)
        let saved = AppReviewHistory(
            lastRequestedAt: recordedDate,
            lastRequestedVersion: "2.5.0",
            completedSessionsSinceLastRequest: 2
        )
        store.save(saved)
        #expect(store.load() == saved)

        let namespaced = AppReviewHistoryStore(defaults: defaults, namespace: UUID().uuidString)
        #expect(namespaced.load() == AppReviewHistory())

        store.save(AppReviewHistory(
            lastRequestedAt: nil,
            lastRequestedVersion: nil,
            completedSessionsSinceLastRequest: -4
        ))
        #expect(store.load() == AppReviewHistory(
            lastRequestedAt: nil,
            lastRequestedVersion: nil,
            completedSessionsSinceLastRequest: 0
        ))
    }
}
