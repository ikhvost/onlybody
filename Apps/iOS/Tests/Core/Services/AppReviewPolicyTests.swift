import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct AppReviewPolicyTests {
    private let policy = AppReviewPolicy()
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    @Test func requiresMinimumCompletedSessionsBeforeFirstPrompt() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        for count in 0..<3 {
            #expect(!policy.shouldRequestReview(
                totalCompletedSessions: count,
                history: AppReviewHistory(),
                currentVersion: "2.5.0",
                now: now,
                calendar: calendar
            ))
        }

        #expect(policy.shouldRequestReview(
            totalCompletedSessions: 3,
            history: AppReviewHistory(),
            currentVersion: "2.5.0",
            now: now,
            calendar: calendar
        ))
        #expect(policy.shouldRequestReview(
            totalCompletedSessions: 12,
            history: AppReviewHistory(),
            currentVersion: "2.5.0",
            now: now,
            calendar: calendar
        ))
    }

    @Test func blocksRepeatPromptInSameMarketingVersion() throws {
        let lastDate = Date(timeIntervalSince1970: 1_700_000_000)
        let later = try #require(calendar.date(byAdding: .day, value: 200, to: lastDate))
        let history = AppReviewHistory(
            lastRequestedAt: lastDate,
            lastRequestedVersion: "2.5.0",
            completedSessionsSinceLastRequest: 10
        )

        #expect(!policy.shouldRequestReview(
            totalCompletedSessions: 13,
            history: history,
            currentVersion: "2.5.0",
            now: later,
            calendar: calendar
        ))
        #expect(policy.shouldRequestReview(
            totalCompletedSessions: 13,
            history: history,
            currentVersion: "2.5.1",
            now: later,
            calendar: calendar
        ))
    }

    @Test func enforces120DayCooldownAndBlocksBackwardsClock() throws {
        let lastDate = Date(timeIntervalSince1970: 1_700_000_000)
        let history = AppReviewHistory(
            lastRequestedAt: lastDate,
            lastRequestedVersion: "2.5.0",
            completedSessionsSinceLastRequest: 5
        )
        let day119 = try #require(calendar.date(byAdding: .day, value: 119, to: lastDate))
        let day120 = try #require(calendar.date(byAdding: .day, value: 120, to: lastDate))
        let earlier = try #require(calendar.date(byAdding: .day, value: -1, to: lastDate))

        #expect(!policy.shouldRequestReview(
            totalCompletedSessions: 8,
            history: history,
            currentVersion: "2.6.0",
            now: day119,
            calendar: calendar
        ))
        #expect(!policy.shouldRequestReview(
            totalCompletedSessions: 8,
            history: history,
            currentVersion: "2.6.0",
            now: earlier,
            calendar: calendar
        ))
        #expect(policy.shouldRequestReview(
            totalCompletedSessions: 8,
            history: history,
            currentVersion: "2.6.0",
            now: day120,
            calendar: calendar
        ))
    }

    @Test func requiresThreeNewSessionsSinceLastRequest() throws {
        let lastDate = Date(timeIntervalSince1970: 1_700_000_000)
        let later = try #require(calendar.date(byAdding: .day, value: 150, to: lastDate))

        for recentCount in 0..<3 {
            let history = AppReviewHistory(
                lastRequestedAt: lastDate,
                lastRequestedVersion: "2.5.0",
                completedSessionsSinceLastRequest: recentCount
            )
            #expect(!policy.shouldRequestReview(
                totalCompletedSessions: 10,
                history: history,
                currentVersion: "2.6.0",
                now: later,
                calendar: calendar
            ))
        }

        let eligibleHistory = AppReviewHistory(
            lastRequestedAt: lastDate,
            lastRequestedVersion: "2.5.0",
            completedSessionsSinceLastRequest: 3
        )
        #expect(policy.shouldRequestReview(
            totalCompletedSessions: 10,
            history: eligibleHistory,
            currentVersion: "2.6.0",
            now: later,
            calendar: calendar
        ))
    }

    @Test func handlesEmptyCurrentVersionWithoutVersionBlocking() throws {
        let lastDate = Date(timeIntervalSince1970: 1_700_000_000)
        let later = try #require(calendar.date(byAdding: .day, value: 120, to: lastDate))
        let history = AppReviewHistory(
            lastRequestedAt: lastDate,
            lastRequestedVersion: "2.5.0",
            completedSessionsSinceLastRequest: 3
        )

        #expect(policy.shouldRequestReview(
            totalCompletedSessions: 6,
            history: history,
            currentVersion: "",
            now: later,
            calendar: calendar
        ))
    }
}
