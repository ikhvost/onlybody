import Foundation
import Observation

/// Formats detached historical results using the current display unit and coordinates edit/delete actions.
@MainActor @Observable final class SessionDetailViewModel {
    private(set) var session: SessionSnapshot
    private let sessions: (any SessionRepository)?
    private let preferences: WorkoutPreferences
    private let healthWorkouts: (any HealthWorkoutClient)?

    private(set) var isDeleting = false
    private(set) var errorMessage: String?

    var canDelete: Bool { sessions != nil }
    var items: [SessionItemSnapshot] { session.items.sorted { $0.order < $1.order } }
    var formattedDate: String {
        session.date.formatted(.dateTime.weekday(.wide).month(.wide).day().locale(preferences.appLanguage.resolvedLocale))
    }

    init(
        session: SessionSnapshot,
        sessions: (any SessionRepository)? = nil,
        preferences: WorkoutPreferences = WorkoutPreferences(),
        healthWorkouts: (any HealthWorkoutClient)? = nil
    ) {
        self.session = session
        self.sessions = sessions
        self.preferences = preferences
        self.healthWorkouts = healthWorkouts
    }

    func weightText(kilograms: Double?) -> String {
        guard let kilograms else { return "—" }
        return preferences.weightUnit.formatted(kilograms: kilograms)
    }

    func apply(_ updated: SessionSnapshot) {
        session = updated
    }

    func clearError() {
        errorMessage = nil
    }

    func delete() async -> Bool {
        guard let sessions, !isDeleting else { return false }
        isDeleting = true
        errorMessage = nil
        defer { isDeleting = false }
        do {
            try await sessions.delete(by: session.id)
            if let healthWorkouts {
                try? await healthWorkouts.deleteWorkout(sessionID: session.id)
            }
            return true
        } catch {
            errorMessage = preferences.appLanguage.resolvedLocale.string(.uiCouldNotDeleteSession)
            return false
        }
    }
}
