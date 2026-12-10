import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct StarterProgramBuilderTests {
    @Test
    func buildWorkoutsProducesEditableManualWorkoutsWithOrderedItems() throws {
        let pushUps = ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest", equipment: ["None"])
        let plank = ExerciseSnapshot(name: "Plank", primaryMuscle: "Core", equipment: ["None"])
        let program = StarterProgram(
            id: "sample",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon", "Wed", "Fri"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Plank", sets: 3, targetReps: 45, restSeconds: 45),
                    ]
                ),
            ]
        )

        let workouts = try StarterProgramBuilder().buildWorkouts(
            from: program,
            exercises: [plank, pushUps],
            locale: Locale(identifier: "en")
        )

        #expect(workouts.count == 1)
        let workout = workouts[0]
        #expect(workout.name == "Full Body")
        #expect(workout.mode == WorkoutMode.manual.rawValue)
        #expect(workout.targetMuscleGroups.isEmpty)
        #expect(workout.scheduledDays == ["Mon", "Wed", "Fri"])
        #expect(workout.durationMinutes == nil)
        #expect(workout.restSeconds == 60)
        #expect(workout.smartSettings == nil)
        #expect(workout.items.map(\.order) == [0, 1])
        #expect(workout.items.map { $0.exercise?.name } == ["Standard Push-Ups", "Plank"])
        #expect(workout.items[0].sets == 3)
        #expect(workout.items[0].targetReps == 12)
        #expect(workout.items[0].restSeconds == 60)
        #expect(workout.items[1].targetReps == 45)
        #expect(workout.items[1].isTimed == true)
    }

    @Test
    func buildWorkoutsLocalizesWorkoutNames() throws {
        let pushUps = ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest", equipment: ["None"])
        let program = StarterProgram(
            id: "upper",
            title: .starterUpperLowerTitle,
            subtitle: .starterUpperLowerSubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutUpperBody,
                    scheduledDays: ["Mon", "Thu"],
                    restSeconds: 60,
                    items: [StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60)]
                ),
            ]
        )

        let workouts = try StarterProgramBuilder().buildWorkouts(
            from: program,
            exercises: [pushUps],
            locale: Locale(identifier: "uk")
        )

        #expect(workouts[0].name == "Верх тіла")
    }

    @Test
    func buildWorkoutsThrowsWhenExerciseIsMissing() {
        let program = StarterProgram(
            id: "missing",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon"],
                    restSeconds: 60,
                    items: [StarterProgramItem(exerciseName: "Nonexistent Exercise", sets: 3, targetReps: 10, restSeconds: 60)]
                ),
            ]
        )

        #expect(throws: StarterProgramError.missingExercises(["Nonexistent Exercise"])) {
            try StarterProgramBuilder().buildWorkouts(
                from: program,
                exercises: [],
                locale: Locale(identifier: "en")
            )
        }
    }

    @Test
    func buildWorkoutsThrowsWhenProgramOrWorkoutHasNoItems() {
        let emptyProgram = StarterProgram(
            id: "empty",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: []
        )
        #expect(throws: StarterProgramError.emptyProgram) {
            try StarterProgramBuilder().buildWorkouts(
                from: emptyProgram,
                exercises: [],
                locale: Locale(identifier: "en")
            )
        }

        let emptyWorkout = StarterProgram(
            id: "empty-workout",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon"],
                    restSeconds: 60,
                    items: []
                ),
            ]
        )
        #expect(throws: StarterProgramError.emptyProgram) {
            try StarterProgramBuilder().buildWorkouts(
                from: emptyWorkout,
                exercises: [],
                locale: Locale(identifier: "en")
            )
        }
    }

    @Test
    func bundledCatalogResolvesAllStarterPrograms() throws {
        let exercises = try TestCatalogCache.exercises()
        let catalogByName = Dictionary(exercises.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        let programs = StarterProgramCatalog.programs
        let en = Locale(identifier: "en")

        #expect(programs.count == 4)
        #expect(Set(programs.map(\.id)).count == programs.count)

        for program in programs {
            #expect(!en.string(program.title).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            #expect(!en.string(program.subtitle).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            for template in program.workouts {
                #expect(WorkoutTimingOptions.rests.contains(template.restSeconds))
                for day in template.scheduledDays {
                    #expect(Weekdays.shortNames.contains(day))
                }
                for item in template.items {
                    #expect(WorkoutTimingOptions.rests.contains(item.restSeconds))
                    #expect(item.sets > 0 && item.targetReps > 0)
                    #expect(catalogByName[item.exerciseName] != nil)
                }
            }

            let built = try StarterProgramBuilder().buildWorkouts(
                from: program,
                exercises: exercises,
                locale: en
            )
            #expect(built.count == program.workouts.count)
            #expect(built.allSatisfy { $0.mode == WorkoutMode.manual.rawValue && !$0.items.isEmpty })
        }

        #if ONLYWEIGHTS
        let dumbbells = try #require(programs.first { $0.id == "dumbbells-only" })
        for item in dumbbells.workouts.flatMap(\.items) {
            #expect(catalogByName[item.exerciseName]?.equipment == ["Dumbbells"])
        }
        #else
        let noEquipment = try #require(programs.first { $0.id == "no-equipment-home" })
        for item in noEquipment.workouts.flatMap(\.items) {
            #expect(catalogByName[item.exerciseName]?.equipment == ["None"])
        }
        #endif
    }
}
