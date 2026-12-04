import Foundation
import Observation

/// Reads historical name snapshots; catalog UUID changes never hide past performances.
@MainActor
@Observable
final class ExerciseHistoryViewModel {
    let exerciseName: String
    private let sessions: any SessionRepository
    private let preferences: WorkoutPreferences
    private(set) var entries: [ExerciseHistoryEntry] = []
    private(set) var isLoading = false
    private var loadFailed = false
    var errorMessage: String? { loadFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotLoadExerciseHistory) : nil }

    init(exerciseName: String, sessions: any SessionRepository, preferences: WorkoutPreferences = WorkoutPreferences()) {
        self.exerciseName = exerciseName
        self.sessions = sessions
        self.preferences = preferences
    }

    func weightText(kilograms: Double?) -> String {
        kilograms.map { preferences.weightUnit.formatted(kilograms: $0) } ?? "—"
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        loadFailed = false
        defer { isLoading = false }
        do {
            let history = try await sessions.allSessions()
            entries = history.compactMap { session in
                let matchingItems = session.items.filter {
                    $0.exerciseName == exerciseName && !$0.setReps.isEmpty
                }.sorted { $0.order < $1.order }
                guard !matchingItems.isEmpty else { return nil }
                return ExerciseHistoryEntry(
                    id: session.id, date: session.date, workoutName: session.workoutName, items: matchingItems
                )
            }.sorted {
                if $0.date != $1.date { return $0.date > $1.date }
                return $0.id.uuidString < $1.id.uuidString
            }
        } catch {
            loadFailed = true
        }
    }
}
