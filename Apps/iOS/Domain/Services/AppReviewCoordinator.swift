import Foundation

/// Coordinates automatic StoreKit review prompts outside active workouts with frequency throttling.
@MainActor
final class AppReviewCoordinator {
    private let sessions: any SessionRepository
    private let client: (any AppReviewClient)?
    private let policy: AppReviewPolicy
    private let time: any WorkoutTimeSource
    private let calendar: Calendar
    private let currentVersion: String
    private let presentationDelay: Duration
    private let saveHistory: @MainActor (AppReviewHistory) -> Void

    private(set) var history: AppReviewHistory
    private var lastRecordedSessionID: UUID?
    private var hasPendingCompletedSession = false
    private var pendingRequestID: UUID?
    private(set) var pendingPromptTask: Task<Void, Never>?

    init(
        sessions: any SessionRepository,
        client: (any AppReviewClient)? = nil,
        policy: AppReviewPolicy = AppReviewPolicy(),
        time: any WorkoutTimeSource = SystemWorkoutTimeSource(),
        calendar: Calendar = .autoupdatingCurrent,
        currentVersion: String = "",
        presentationDelay: Duration = .milliseconds(600),
        initialHistory: AppReviewHistory = AppReviewHistory(),
        saveHistory: @escaping @MainActor (AppReviewHistory) -> Void = { _ in }
    ) {
        self.sessions = sessions
        self.client = client
        self.policy = policy
        self.time = time
        self.calendar = calendar
        self.currentVersion = currentVersion
        self.presentationDelay = presentationDelay
        self.history = initialHistory
        self.saveHistory = saveHistory
    }

    /// Records a newly saved workout session and marks a pending return from training.
    func recordCompletedSession(id: UUID) {
        guard lastRecordedSessionID != id else { return }
        lastRecordedSessionID = id
        hasPendingCompletedSession = true
        if history.lastRequestedAt != nil {
            history.completedSessionsSinceLastRequest += 1
            saveHistory(history)
        }
    }

    /// Schedules a delayed eligibility check after the active workout UI has dismissed.
    func schedulePromptIfEligible(canPresent: @escaping @MainActor () -> Bool) {
        guard hasPendingCompletedSession else { return }
        hasPendingCompletedSession = false
        cancelPendingPrompt()
        guard client != nil else { return }

        let requestID = UUID()
        pendingRequestID = requestID
        pendingPromptTask = Task { [weak self] in
            await self?.evaluateAndRequest(requestID: requestID, canPresent: canPresent)
        }
    }

    /// Cancels any pending delayed review evaluation.
    func cancelPendingPrompt() {
        pendingRequestID = nil
        pendingPromptTask?.cancel()
        pendingPromptTask = nil
    }

    private func evaluateAndRequest(requestID: UUID, canPresent: @escaping @MainActor () -> Bool) async {
        defer {
            if pendingRequestID == requestID {
                pendingPromptTask = nil
                pendingRequestID = nil
            }
        }

        if presentationDelay > .zero {
            do {
                try await time.sleep(for: presentationDelay)
            } catch {
                return
            }
        }

        guard !Task.isCancelled, pendingRequestID == requestID, canPresent() else { return }
        guard let totalSessions = try? await sessions.allSessions().count else { return }
        guard !Task.isCancelled, pendingRequestID == requestID, canPresent() else { return }

        let now = time.now
        guard policy.shouldRequestReview(
            totalCompletedSessions: totalSessions,
            history: history,
            currentVersion: currentVersion,
            now: now,
            calendar: calendar
        ) else {
            return
        }

        guard let client, client.requestReview() else { return }
        history = AppReviewHistory(
            lastRequestedAt: now,
            lastRequestedVersion: currentVersion.isEmpty ? nil : currentVersion,
            completedSessionsSinceLastRequest: 0
        )
        saveHistory(history)
    }
}
