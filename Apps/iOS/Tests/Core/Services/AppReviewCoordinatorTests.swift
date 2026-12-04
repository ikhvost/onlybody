import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct AppReviewCoordinatorTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        return calendar
    }()

    @Test func waitsForSettlingDelayAndPromptsOnThirdSavedSession() async {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()]
        let client = MockAppReviewClient()
        let time = ManualWorkoutTimeSource()
        var savedHistories: [AppReviewHistory] = []
        let coordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .milliseconds(600),
            saveHistory: { savedHistories.append($0) }
        )

        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { true }
        await time.waitForSleepers(1)
        #expect(client.requestCount == 0)

        time.advance(seconds: 0.5)
        await Task.yield()
        #expect(client.requestCount == 0)

        time.advance(seconds: 0.2)
        await coordinator.pendingPromptTask?.value
        #expect(client.requestCount == 1)
        #expect(coordinator.history.lastRequestedAt == time.now)
        #expect(coordinator.history.lastRequestedVersion == "2.5.0")
        #expect(coordinator.history.completedSessionsSinceLastRequest == 0)
        #expect(savedHistories.count == 1)
    }

    @Test func ignoresDismissalWithoutSavedSessionAndDeduplicatesSameSessionID() async {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()]
        let client = MockAppReviewClient()
        let time = ManualWorkoutTimeSource()
        let coordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .zero,
            initialHistory: AppReviewHistory(lastRequestedAt: Date(timeIntervalSince1970: 1_600_000_000))
        )

        coordinator.schedulePromptIfEligible { true }
        #expect(coordinator.pendingPromptTask == nil)
        #expect(client.requestCount == 0)
        #expect(coordinator.history.completedSessionsSinceLastRequest == 0)

        let sessionID = UUID()
        coordinator.recordCompletedSession(id: sessionID)
        coordinator.recordCompletedSession(id: sessionID)
        #expect(coordinator.history.completedSessionsSinceLastRequest == 1)
    }

    @Test func cancelPendingPromptStopsEvaluationWithoutRecordingPrompt() async {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()]
        let client = MockAppReviewClient()
        let time = ManualWorkoutTimeSource()
        let coordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .milliseconds(600)
        )

        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { true }
        await time.waitForSleepers(1)

        let pendingTask = coordinator.pendingPromptTask
        coordinator.cancelPendingPrompt()
        time.advance(seconds: 1)
        await pendingTask?.value

        #expect(client.requestCount == 0)
        #expect(coordinator.history.lastRequestedAt == nil)
    }

    @Test func respectsCanPresentClientFailureAndRepositoryErrors() async {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()]
        let client = MockAppReviewClient()
        let time = ManualWorkoutTimeSource()
        var savedCount = 0
        let coordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .zero,
            saveHistory: { _ in savedCount += 1 }
        )

        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { false }
        await coordinator.pendingPromptTask?.value
        #expect(client.requestCount == 0)
        #expect(savedCount == 0)

        sessions.shouldThrow = true
        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { true }
        await coordinator.pendingPromptTask?.value
        #expect(client.requestCount == 0)
        #expect(savedCount == 0)

        sessions.shouldThrow = false
        client.shouldSucceed = false
        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { true }
        await coordinator.pendingPromptTask?.value
        #expect(client.requestCount == 1)
        #expect(coordinator.history.lastRequestedAt == nil)
        #expect(savedCount == 0)
    }

    @Test func tracksPostPromptCountWhenClientIsNilAndAllowsNextVersionAfterCooldown() async {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()]
        let time = ManualWorkoutTimeSource()
        let nilClientCoordinator = AppReviewCoordinator(
            sessions: sessions,
            client: nil,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .zero,
            initialHistory: AppReviewHistory(
                lastRequestedAt: time.now,
                lastRequestedVersion: "2.5.0",
                completedSessionsSinceLastRequest: 0
            )
        )

        nilClientCoordinator.recordCompletedSession(id: UUID())
        nilClientCoordinator.schedulePromptIfEligible { true }
        #expect(nilClientCoordinator.pendingPromptTask == nil)
        #expect(nilClientCoordinator.history.completedSessionsSinceLastRequest == 1)

        let client = MockAppReviewClient()
        let firstCoordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .zero
        )
        firstCoordinator.recordCompletedSession(id: UUID())
        firstCoordinator.schedulePromptIfEligible { true }
        await firstCoordinator.pendingPromptTask?.value
        #expect(client.requestCount == 1)

        var carriedHistory = firstCoordinator.history
        time.advance(seconds: 120 * 86_400)
        sessions.stubbedSessions.append(contentsOf: [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()])

        let nextVersionCoordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.6.0",
            presentationDelay: .zero,
            initialHistory: carriedHistory,
            saveHistory: { carriedHistory = $0 }
        )

        for index in 0..<3 {
            nextVersionCoordinator.recordCompletedSession(id: UUID())
            nextVersionCoordinator.schedulePromptIfEligible { true }
            await nextVersionCoordinator.pendingPromptTask?.value
            if index < 2 {
                #expect(client.requestCount == 1)
                #expect(carriedHistory.completedSessionsSinceLastRequest == index + 1)
            } else {
                #expect(client.requestCount == 2)
                #expect(carriedHistory.lastRequestedVersion == "2.6.0")
                #expect(carriedHistory.completedSessionsSinceLastRequest == 0)
            }
        }
    }

    @Test func overlappingScheduleCancelsOlderTaskWithoutClearingNewerTask() async {
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(), SessionSnapshot(), SessionSnapshot()]
        let client = MockAppReviewClient()
        let time = ManualWorkoutTimeSource()
        let coordinator = AppReviewCoordinator(
            sessions: sessions,
            client: client,
            time: time,
            calendar: calendar,
            currentVersion: "2.5.0",
            presentationDelay: .milliseconds(600)
        )

        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { true }
        await time.waitForSleepers(1)
        let firstTask = coordinator.pendingPromptTask

        coordinator.recordCompletedSession(id: UUID())
        coordinator.schedulePromptIfEligible { true }
        await firstTask?.value
        #expect(coordinator.pendingPromptTask != nil)

        await time.waitForSleepers(1)
        time.advance(seconds: 0.7)
        await coordinator.pendingPromptTask?.value
        #expect(client.requestCount == 1)
        #expect(coordinator.pendingPromptTask == nil)
    }
}
