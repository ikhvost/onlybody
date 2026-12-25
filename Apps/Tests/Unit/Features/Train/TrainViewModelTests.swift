import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct TrainViewModelTests {
    @Test
    func loadPopulatesWorkouts() async {
        let workoutRepo = MockWorkoutRepository()

        var fullBody = WorkoutSnapshot()
        fullBody.name = "Full Body"
        fullBody.scheduledDays = ["Mon", "Wed", "Fri"]

        var upperBody = WorkoutSnapshot()
        upperBody.name = "Upper Body"
        upperBody.scheduledDays = ["Tue", "Thu"]

        workoutRepo.stubbedWorkouts = [fullBody, upperBody]

        let viewModel = TrainViewModel(workouts: workoutRepo, appName: "OnlyBody")
        await viewModel.load()

        #expect(viewModel.workouts.count == 2)
        #expect(viewModel.workouts.map(\.name) == ["Full Body", "Upper Body"])
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.isLoading == false)
    }

    @Test
    func todaysWorkoutsFiltersCorrectly() async throws {
        let workoutRepo = MockWorkoutRepository()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let monday = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 12)))

        var fullBody = WorkoutSnapshot()
        fullBody.name = "Full Body"
        fullBody.scheduledDays = ["Mon", "Fri"]

        var upperBody = WorkoutSnapshot()
        upperBody.name = "Upper Body"
        upperBody.scheduledDays = ["Wed"]

        workoutRepo.stubbedWorkouts = [fullBody, upperBody]

        let viewModel = TrainViewModel(workouts: workoutRepo, appName: "OnlyBody", now: { monday }, calendar: calendar)
        await viewModel.load()

        #expect(viewModel.todaysWorkouts.map(\.name) == ["Full Body"])
        #expect(viewModel.otherWorkouts.map(\.name) == ["Upper Body"])
    }

    @Test
    func loadSetsErrorMessageWhenRepositoryFails() async {
        let workoutRepo = MockWorkoutRepository()
        workoutRepo.shouldThrow = true

        let viewModel = TrainViewModel(workouts: workoutRepo, appName: "OnlyBody")
        await viewModel.load()

        #expect(viewModel.workouts.isEmpty)
        #expect(viewModel.errorMessage == "Could not load workouts.")
        #expect(viewModel.isLoading == false)
    }

    @Test
    func installStarterProgramSavesWorkoutsRefreshesListAndNotifiesSchedule() async {
        let workoutRepo = MockWorkoutRepository()
        let exerciseRepo = MockExerciseRepository()
        exerciseRepo.stubbedAllExercises = [
            ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest", equipment: ["None"]),
            ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads", equipment: ["None"]),
        ]
        var scheduleChangedCount = 0
        let program = StarterProgram(
            id: "split",
            title: .starterUpperLowerTitle,
            subtitle: .starterUpperLowerSubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutUpperBody,
                    scheduledDays: ["Mon", "Thu"],
                    restSeconds: 60,
                    items: [StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60)]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutLowerBody,
                    scheduledDays: ["Tue", "Fri"],
                    restSeconds: 60,
                    items: [StarterProgramItem(exerciseName: "Squats", sets: 4, targetReps: 15, restSeconds: 60)]
                ),
            ]
        )

        let viewModel = TrainViewModel(
            workouts: workoutRepo,
            appName: "OnlyBody",
            exercises: exerciseRepo,
            starterPrograms: [program],
            onScheduleChanged: { scheduleChangedCount += 1 },
            locale: { Locale(identifier: "en") }
        )
        await viewModel.installStarterProgram(program)

        #expect(workoutRepo.savedWorkouts.count == 2)
        #expect(viewModel.workouts.map(\.name) == ["Lower Body", "Upper Body"])
        #expect(viewModel.installingProgramID == nil)
        #expect(viewModel.installErrorMessage == nil)
        #expect(scheduleChangedCount == 1)
    }

    @Test
    func installStarterProgramSetsErrorWhenSaveFails() async {
        let workoutRepo = MockWorkoutRepository()
        workoutRepo.shouldThrow = true
        let exerciseRepo = MockExerciseRepository()
        exerciseRepo.stubbedAllExercises = [
            ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest", equipment: ["None"]),
        ]
        var scheduleChangedCount = 0
        let program = StarterProgram(
            id: "full-body",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon"],
                    restSeconds: 60,
                    items: [StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60)]
                ),
            ]
        )

        let viewModel = TrainViewModel(
            workouts: workoutRepo,
            appName: "OnlyBody",
            exercises: exerciseRepo,
            starterPrograms: [program],
            onScheduleChanged: { scheduleChangedCount += 1 },
            locale: { Locale(identifier: "en") }
        )
        await viewModel.installStarterProgram(program)

        #expect(viewModel.workouts.isEmpty)
        #expect(viewModel.installingProgramID == nil)
        #expect(viewModel.installErrorMessage == "Could not add starter program.")
        #expect(scheduleChangedCount == 0)
    }

    @Test
    func installStarterProgramSetsErrorWhenExercisesFailOrMissing() async {
        let workoutRepo = MockWorkoutRepository()
        let exerciseRepo = MockExerciseRepository()
        exerciseRepo.shouldThrow = true
        let program = StarterProgram(
            id: "full-body",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon"],
                    restSeconds: 60,
                    items: [StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60)]
                ),
            ]
        )

        let viewModel = TrainViewModel(
            workouts: workoutRepo,
            appName: "OnlyBody",
            exercises: exerciseRepo,
            starterPrograms: [program],
            locale: { Locale(identifier: "en") }
        )
        await viewModel.installStarterProgram(program)

        #expect(workoutRepo.savedWorkouts.isEmpty)
        #expect(viewModel.installErrorMessage == "Could not add starter program.")

        exerciseRepo.shouldThrow = false
        exerciseRepo.stubbedAllExercises = []
        await viewModel.installStarterProgram(program)

        #expect(workoutRepo.savedWorkouts.isEmpty)
        #expect(viewModel.installErrorMessage == "Could not add starter program.")
    }

}
