import Foundation

/// Evaluates whether the user is eligible for an automatic App Store review prompt.
nonisolated struct AppReviewPolicy: Sendable {
    var minimumCompletedSessions: Int = 3
    var minimumSessionsSinceLastRequest: Int = 3
    var minimumDaysBetweenRequests: Int = 120

    func shouldRequestReview(
        totalCompletedSessions: Int,
        history: AppReviewHistory,
        currentVersion: String,
        now: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) -> Bool {
        guard totalCompletedSessions >= minimumCompletedSessions else { return false }

        if let lastVersion = history.lastRequestedVersion,
           !lastVersion.isEmpty,
           !currentVersion.isEmpty,
           currentVersion == lastVersion {
            return false
        }

        if let lastRequestedAt = history.lastRequestedAt {
            guard history.completedSessionsSinceLastRequest >= minimumSessionsSinceLastRequest else {
                return false
            }
            guard let earliestNextDate = calendar.date(
                byAdding: .day,
                value: minimumDaysBetweenRequests,
                to: lastRequestedAt
            ), now >= earliestNextDate else {
                return false
            }
        }

        return true
    }
}
