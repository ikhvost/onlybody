import Foundation
import Observation

/// Loads one saved template and derives its muscle summary without writing data.
@MainActor @Observable
final class WorkoutOverviewViewModel {
    private let locale: @MainActor () -> Locale
    private let repository: any WorkoutRepository
    let workoutID: UUID
    private(set) var workout: WorkoutSnapshot?
    private(set) var isLoading = false
    private var loadFailed = false
    var errorMessage: String? { loadFailed ? locale().string(.uiCouldNotLoadWorkout) : nil }
    var summary: WorkoutMuscleSummary { WorkoutMuscleSummaryCalculator().calculate(items: workout?.items ?? []) }
    var items: [WorkoutItemSnapshot] { (workout?.items ?? []).sorted { $0.order < $1.order } }

    init(workoutID: UUID, workouts: any WorkoutRepository, locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent }) {
        self.locale = locale
        self.workoutID = workoutID
        repository = workouts
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        loadFailed = false
        defer { isLoading = false }
        do { workout = try await repository.workout(by: workoutID) } catch { loadFailed = true }
    }
}
