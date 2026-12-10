import Foundation
import Observation

@MainActor
@Observable
final class TrainViewModel {
    private let locale: @MainActor () -> Locale
    private let activeWorkouts: (any ActiveWorkoutRepository)?
    private let exercisesRepository: (any ExerciseRepository)?
    private let workoutsRepository: any WorkoutRepository
    private let onScheduleChanged: @MainActor () async -> Void
    let starterPrograms: [StarterProgram]

    var workouts: [WorkoutSnapshot] = []
    var isLoading = false
    private(set) var installingProgramID: String?
    private var loadFailed = false
    private var installFailed = false
    var errorMessage: String? { loadFailed ? locale().string(.uiCouldNotLoadWorkouts) : nil }
    var installErrorMessage: String? { installFailed ? locale().string(.starterInstallFailed) : nil }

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
        workouts: any WorkoutRepository,
        appName: String,
        exercises: (any ExerciseRepository)? = nil,
        activeWorkouts: (any ActiveWorkoutRepository)? = nil,
        starterPrograms: [StarterProgram] = StarterProgramCatalog.programs,
        onScheduleChanged: @escaping @MainActor () async -> Void = {},
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .autoupdatingCurrent,
        locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent }
    ) {
        self.locale = locale
        self.exercisesRepository = exercises
        self.activeWorkouts = activeWorkouts
        self.starterPrograms = starterPrograms
        self.onScheduleChanged = onScheduleChanged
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
        installFailed = false
        defer { isLoading = false }

        do {
            workouts = try await workoutsRepository.allWorkouts()
        } catch {
            loadFailed = true
        }
    }

    func installStarterProgram(_ program: StarterProgram) async {
        guard !isLoading, installingProgramID == nil else { return }
        guard let exercisesRepository else {
            installFailed = true
            return
        }
        installingProgramID = program.id
        installFailed = false
        defer { installingProgramID = nil }

        do {
            let exercises = try await exercisesRepository.allExercises()
            let built = try StarterProgramBuilder().buildWorkouts(
                from: program,
                exercises: exercises,
                locale: locale()
            )
            try await workoutsRepository.save(built)
            workouts = try await workoutsRepository.allWorkouts()
            await onScheduleChanged()
        } catch {
            installFailed = true
        }
    }
}
