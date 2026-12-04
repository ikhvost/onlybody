import Foundation
import Observation

@MainActor
@Observable
final class TrainViewModel {
    private let locale: @MainActor () -> Locale
    private let activeWorkouts: (any ActiveWorkoutRepository)?
    private let workoutsRepository: any WorkoutRepository

    var workouts: [WorkoutSnapshot] = []
    var isLoading = false
    private var loadFailed = false
    var errorMessage: String? { loadFailed ? locale().string(.uiCouldNotLoadWorkouts) : nil }

    private let now: () -> Date
    private let calendar: Calendar

    let appName: String

    let dayNames = Weekdays.shortNames

    var todayIndex: Int {
        calendar.component(.weekday, from: now()) - 1
    }

    var todayName: String {
        dayNames[todayIndex]
    }

    var todaysWorkouts: [WorkoutSnapshot] {
        workouts.filter { $0.scheduledDays.contains(todayName) }
    }

    var otherWorkouts: [WorkoutSnapshot] {
        workouts.filter { !$0.scheduledDays.contains(todayName) }
    }

    var dateDisplay: String {
        now().formatted(
            .dateTime
                .weekday(.abbreviated)
                .month(.abbreviated)
                .day()
                .locale(locale())
        )
    }

    init(
        workouts: any WorkoutRepository, appName: String, activeWorkouts: (any ActiveWorkoutRepository)? = nil,
        now: @escaping () -> Date = Date.init, calendar: Calendar = .autoupdatingCurrent,
        locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent }
    ) {
        self.locale = locale
        self.activeWorkouts = activeWorkouts
        self.now = now
        self.calendar = calendar
        self.workoutsRepository = workouts
        self.appName = appName
    }

    func loadActiveWorkout() async throws -> ActiveWorkoutSnapshot? { try await activeWorkouts?.load() }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        loadFailed = false
        defer { isLoading = false }

        do {
            workouts = try await workoutsRepository.allWorkouts()
        } catch {
            loadFailed = true
        }
    }
}
