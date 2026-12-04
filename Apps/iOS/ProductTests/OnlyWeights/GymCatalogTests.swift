import Foundation
import SwiftData
import Testing
@testable import onlyweights

@MainActor
struct GymCatalogTests {
    @Test func requestedUpperBodyMovementsHaveDemonstrationsAndEquipmentFilters() async throws {
        let exercises = try TestCatalogCache.exercises()
        let names = [
            "Machine Chest Press", "Lat Pulldown", "Pec Deck Fly", "Chest-Supported Dumbbell Row",
            "Machine Row", "Barbell Upright Row", "Cable Face Pull", "EZ-Bar Curl",
            "Cable Triceps Pushdown", "Overhead Cable Triceps Extension"
        ]
        for name in names {
            #expect(exercises.contains { $0.name == name })
            #expect(ExerciseDemonstrationCatalog.demonstration(for: name)?.isValid == true)
        }
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = exercises
        let library = LibraryViewModel(exercises: repository)
        await library.load()
        let allGroupedEquipment = ExerciseEquipmentCatalog.filterGroups.flatMap(\.equipment)
        #expect(allGroupedEquipment.count == Set(allGroupedEquipment).count)
        #expect(Set(allGroupedEquipment) == Set(ExerciseCatalog.equipment))
        #expect(library.equipmentOptions == ["Dumbbells", "Barbell", "Machines", "Cables", "Kettlebell", "Bodyweight & Bars"])

        library.selectedFilter = "Back"
        library.selectedEquipment = "Machines"
        library.searchText = "Seated Row"
        #expect(library.filteredExercises.map(\.name) == ["Machine Row"])
        library.selectedFilter = "Shoulders"
        library.selectedEquipment = "Barbell"
        library.searchText = "uPrIgHt"
        #expect(library.filteredExercises.map(\.name) == ["Barbell Upright Row"])
    }

    @Test func bundledCatalogIsCompleteAndDoesNotMutateSeed() throws {
        let seed = try #require(Bundle.main.url(forResource: "default", withExtension: "store"))
        let original = try Data(contentsOf: seed)
        let exercises = try BundledExerciseCatalog.load(from: seed)
        #expect(exercises.count == 184)
        #expect(Set(exercises.map(\.id)).count == 184)
        #expect(Set(exercises.map(\.name)).count == 184)
        #expect(try Data(contentsOf: seed) == original)
        #expect(Set(exercises.map(\.name)) == Set(ExerciseMuscleCatalog.profiles.keys))
        #expect(!exercises.contains { $0.name == "Standard Push-Ups" })
        for exercise in exercises {
            #expect(!exercise.equipment.isEmpty)
            #expect(Set(exercise.equipment).isSubset(of: Set(ExerciseCatalog.equipment)))
            #expect(!exercise.primaryMuscles.isEmpty)
            #expect(Set(exercise.primaryMuscles).isDisjoint(with: exercise.supportingMuscles))
            let diagram = MovementDetailViewModel(exercise: exercise).muscleDiagram
            #expect(diagram.hasHighlightedRegions)
            #expect(Set(diagram.primary.map(\.rawValue)) == Set(exercise.primaryMuscles))
            #expect(Set(diagram.secondary.map(\.rawValue)) == Set(exercise.supportingMuscles))
        }
    }

    @Test func freshInstallLoadsGymLibraryAndSavesWorkoutsAcrossReopen() async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let seed = try #require(Bundle.main.url(forResource: "default", withExtension: "store"))
        let url = directory.appending(path: "default.store")
        try FileManager.default.copyItem(at: seed, to: url)
        let container = try ModelContainer(
            for: Exercise.self, Workout.self, WorkoutItem.self,
            SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self, Session.self, SessionItem.self,
            configurations: ModelConfiguration(url: url)
        )
        let context = ModelContext(container)
        let catalog = try TestCatalogCache.exercises()
        let library = LibraryViewModel(exercises: SwiftDataExerciseRepository(context: context, catalog: catalog))
        await library.load()
        #expect(library.errorMessage == nil)
        #expect(library.allExercises.count == 184)
        #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Session>()) == 0)
        library.selectedFilter = "Quads"
        #expect(Set(library.filteredExercises.map(\.name)) == [
            "Barbell Back Squat", "Leg Press", "Leg Extension", "Barbell Front Squat", "Sumo Barbell Deadlift",
            "Dumbbell Goblet Squat", "Dumbbell Bulgarian Split Squat", "Dumbbell Reverse Lunge",
            "Dumbbell Walking Lunge", "Dumbbell Step-Up", "Hack Squat",
            "Double-Dumbbell Front Squat", "Dumbbell Split Squat", "Dumbbell Lateral Lunge",
            "Smith Machine Squat", "Belt Squat", "Pendulum Squat",
            "Single-Leg Press", "Trap Bar Deadlift",
            "Dumbbell Squat", "Dumbbell Sumo Squat", "Dumbbell Goblet Box Squat", "Dumbbell Forward Lunge",
            "Smith Machine Front Squat", "Smith Machine Bulgarian Split Squat", "Smith Machine Reverse Lunge",
            "Single-Leg Extension", "Barbell Box Squat", "Barbell Walking Lunge",
            "Kettlebell Goblet Squat", "Dumbbell Thruster", "Dumbbell Cossack Squat"
        ])
        library.searchText = "extension"
        #expect(Set(library.filteredExercises.map(\.name)) == ["Leg Extension", "Single-Leg Extension"])
        library.selectedFilter = "Serratus"
        library.searchText = ""
        #expect(Set(library.filteredExercises.map(\.name)) == ["Cable Serratus Punch", "Dumbbell Serratus Punch"])
        library.selectedFilter = "All"
        library.selectedEquipment = "Kettlebell"
        #expect(Set(library.filteredExercises.map(\.name)) == [
            "Single-Arm Kettlebell Row", "Kettlebell Clean and Press", "Kettlebell Goblet Squat",
            "Kettlebell Swing", "Kettlebell Romanian Deadlift", "Kettlebell Turkish Get-Up", "Kettlebell Windmill"
        ])
        library.selectedEquipment = nil
        library.selectedFilter = "Back"
        library.selectedEquipment = "Bodyweight & Bars"
        library.searchText = "wEiGhTeD"
        #expect(Set(library.filteredExercises.map(\.name)) == [
            "Weighted Pull-Ups", "Weighted Chin-Ups", "Weighted 45-Degree Back Extension"
        ])
        library.searchText = "Pull-up Bar"
        #expect(Set(library.filteredExercises.map(\.name)) == ["Weighted Pull-Ups", "Weighted Chin-Ups"])
        library.searchText = ""
        library.selectedFilter = "Chest"
        library.selectedEquipment = "Barbell"
        #expect(library.filteredExercises.contains { $0.name == "Barbell Bench Press" })
        library.selectedEquipment = "Bodyweight & Bars"
        #expect(!library.filteredExercises.contains { $0.name == "Barbell Bench Press" })
        let exercise = try #require(catalog.first { $0.name == "Machine Row" })
        let workout = WorkoutSnapshot(name: "Gym routine", items: [WorkoutItemSnapshot(exercise: exercise)])
        let workouts = SwiftDataWorkoutRepository(context: ModelContext(container), catalog: catalog)
        try await workouts.save(workout)
        let reopened = try ModelContainer(
            for: Exercise.self, Workout.self, WorkoutItem.self,
            SmartWorkoutSettingsRecord.self, SmartDailyVariantRecord.self, Session.self, SessionItem.self,
            configurations: ModelConfiguration(url: url)
        )
        let repository = SwiftDataWorkoutRepository(context: ModelContext(reopened), catalog: catalog)
        #expect(try await repository.workout(by: workout.id)?.items.first?.exercise?.id == exercise.id)
    }

    @Test func movementWithoutVideoNeverStartsLoading() async throws {
        let exercise = ExerciseSnapshot(name: "Custom gym movement without demonstration", primaryMuscle: "Chest")
        let composition = AppComposition(
            configuration: .onlyWeights, exercises: MockExerciseRepository(),
            workouts: MockWorkoutRepository(), sessions: MockSessionRepository(), preferences: WorkoutPreferences(),
            reminders: WorkoutReminderCoordinator(
                preferences: WorkoutPreferences(), workouts: MockWorkoutRepository(), notifications: MockWorkoutNotificationClient()
            ), smartVariants: MockSmartDailyVariantRepository()
        )
        let model = composition.movement(exercise)
        model.loadDemonstration()
        #expect(model.demonstration == nil)
        #expect(model.demonstrationState == .idle)
    }

    @Test func releaseVideosCoverCatalogAndReachMovementDetails() throws {
        let exercises = try TestCatalogCache.exercises()
        let demonstrations = ExerciseDemonstrationCatalog.all
        #expect(demonstrations.count == 184)
        #expect(Set(demonstrations.map(\.id)).count == 184)
        #expect(Set(demonstrations.map(\.exerciseName)) == Set(exercises.map(\.name)))
        #expect(demonstrations.allSatisfy { $0.isValid })
        let composition = AppComposition(
            configuration: .onlyWeights, exercises: MockExerciseRepository(),
            workouts: MockWorkoutRepository(), sessions: MockSessionRepository(), preferences: WorkoutPreferences(),
            reminders: WorkoutReminderCoordinator(
                preferences: WorkoutPreferences(), workouts: MockWorkoutRepository(), notifications: MockWorkoutNotificationClient()
            ), smartVariants: MockSmartDailyVariantRepository()
        )
        for exercise in exercises {
            let model = composition.movement(exercise)
            #expect(model.demonstration?.exerciseName == exercise.name)
            #expect(model.playerDocument?.baseURL.absoluteString == "https://ikhvost.onlyweights")
        }
    }
}
