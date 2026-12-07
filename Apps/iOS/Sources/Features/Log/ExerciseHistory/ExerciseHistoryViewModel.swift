import Foundation
import Observation

/// Reads historical name snapshots; catalog UUID changes never hide past performances.
@MainActor
@Observable
final class ExerciseHistoryViewModel {
    let exerciseName: String
    private let sessions: any SessionRepository
    private let preferences: WorkoutPreferences
    private var hasLoadedOnce = false

    private(set) var entries: [ExerciseHistoryEntry] = []
    private(set) var progress: ExerciseProgressSummary = .empty
    var selectedMetric: ExerciseProgressMetric = .maxWeight
    private(set) var isLoading = false
    private var loadFailed = false

    var errorMessage: String? {
        loadFailed ? preferences.appLanguage.resolvedLocale.string(.uiCouldNotLoadExerciseHistory) : nil
    }

    var weightUnit: WeightUnit { preferences.weightUnit }
    var isTimed: Bool { ExerciseMeasurement.isTimed(exerciseName) }

    init(exerciseName: String, sessions: any SessionRepository, preferences: WorkoutPreferences = WorkoutPreferences()) {
        self.exerciseName = exerciseName
        self.sessions = sessions
        self.preferences = preferences
    }

    func weightText(kilograms: Double?) -> String {
        kilograms.map { preferences.weightUnit.formatted(kilograms: $0) } ?? "—"
    }

    func formattedWeight(_ kilograms: Double, locale: Locale = .current) -> String {
        preferences.weightUnit.formatted(kilograms: kilograms, locale: locale)
    }

    func chartValue(for point: ExerciseProgressPoint) -> Double {
        let raw = point.value(for: selectedMetric)
        return selectedMetric.isWeightMetric ? preferences.weightUnit.value(fromKilograms: raw) : raw
    }

    func formattedMetricValue(_ value: Double, metric: ExerciseProgressMetric, locale: Locale = .current) -> String {
        if metric.isWeightMetric {
            return preferences.weightUnit.formatted(kilograms: value, locale: locale)
        }
        let rounded = Int(value.rounded())
        return locale.string(isTimed ? .uiSecondsCount(rounded) : .uiRepsCount(rounded))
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
            progress = ExerciseProgressCalculator().calculate(entries: entries, isTimed: isTimed)
            if !hasLoadedOnce || !progress.availableMetrics.contains(selectedMetric) {
                selectedMetric = progress.defaultMetric
            }
            hasLoadedOnce = true
        } catch {
            loadFailed = true
        }
    }
}
