import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SmartDirectStartTests {
    private func exercises() throws -> MockExerciseRepository {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = try TestCatalogCache.exercises()
        return repository
    }

    @Test func directStartResolvesTodaysPlanAndOpensExerciseListWithoutAutoStartingOrWriting() async throws {
        let catalog = try exercises()
        let time = ManualWorkoutTimeSource()
        time.now = Date(timeIntervalSince1970: 1_762_050_000)
        let settings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 30, equipmentMode: .standardGym)
        )
        let staleItem = WorkoutItemSnapshot(exercise: ExerciseSnapshot(name: "Stale Template Move", primaryMuscle: "Chest"))
        let workout = WorkoutSnapshot(
            name: "Daily Full Body",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: settings.configuration.targetMuscleGroups,
            durationMinutes: settings.configuration.durationMinutes,
            smartSettings: settings,
            items: [staleItem]
        )
        let expected = try await SmartDailyPlanner(variants: MockSmartDailyVariantRepository()).resolve(
            workout: workout,
            settings: settings,
            exercises: catalog.stubbedAllExercises,
            date: time.now
        )
        let firstItem = try #require(expected.items.first)
        let firstName = try #require(firstItem.exercise?.name)

        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        let variants = MockSmartDailyVariantRepository()
        let sessions = MockSessionRepository()
        sessions.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(
            exerciseName: firstName,
            setReps: [42],
            weightKg: 55,
            setWeightsKg: [55]
        )])]

        let active = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: sessions,
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                smartVariants: variants,
                smartEquipmentMode: .standardGym
            )
        )
        await active.load()

        #expect(!active.hasStarted)
        #expect(active.showsExerciseList)
        #expect(active.smartConfiguration == settings.configuration)
        #expect(active.items.count == expected.items.count)
        #expect(zip(active.items, expected.items).allSatisfy { lhs, rhs in
            lhs.order == rhs.order && lhs.sets == rhs.sets && lhs.targetReps == rhs.targetReps
                && lhs.restSeconds == rhs.restSeconds && lhs.exercise?.name == rhs.exercise?.name
        })
        #expect(active.items.first?.id != staleItem.id)
        #expect(variants.writes.isEmpty)
        let resolvedFirst = try #require(active.items.first)
        let firstRow = active.row(WorkoutSetID(itemID: resolvedFirst.id, index: 0))
        #expect(firstRow.reps == resolvedFirst.targetReps)
        #expect(firstRow.weightKg == 55)
        active.cleanup()
    }

    @Test func directStartHonorsCachedDailyEditsAndRotatesOnNextDay() async throws {
        let catalog = try exercises()
        let time = ManualWorkoutTimeSource()
        let dayOne = Date(timeIntervalSince1970: 1_762_050_000)
        time.now = dayOne
        let settings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 30, equipmentMode: .standardGym)
        )
        let workout = WorkoutSnapshot(
            name: "Smart Rotating",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: settings.configuration.targetMuscleGroups,
            durationMinutes: settings.configuration.durationMinutes,
            smartSettings: settings
        )
        let customItem = WorkoutItemSnapshot(
            order: 0,
            sets: 4,
            targetReps: 9,
            restSeconds: 60,
            exercise: ExerciseSnapshot(name: "Custom Day 1", primaryMuscle: "Chest")
        )
        let cached = SmartDailyVariant(
            workoutID: workout.id,
            localDay: SmartPlanningClock().localDay(at: dayOne),
            settingsRevision: settings.revision,
            items: [customItem],
            estimatedSeconds: 900,
            uncoveredNeeds: [],
            createdAt: dayOne
        )
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        let variants = MockSmartDailyVariantRepository()
        variants.variants = [cached]

        let firstDayActive = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                smartVariants: variants,
                smartEquipmentMode: .standardGym
            )
        )
        await firstDayActive.load()
        #expect(firstDayActive.items == [customItem])
        #expect(variants.writes.isEmpty)
        firstDayActive.cleanup()

        time.advance(seconds: 86_400)
        let secondDayActive = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                smartVariants: variants,
                smartEquipmentMode: .standardGym
            )
        )
        await secondDayActive.load()
        #expect(!secondDayActive.items.isEmpty)
        #expect(secondDayActive.items != [customItem])
        #expect(variants.writes.isEmpty)
        secondDayActive.cleanup()
    }

    @Test func directStartRecoveryPreservesSmartConfigurationAndResolvedExercises() async throws {
        let catalog = try exercises()
        let time = ManualWorkoutTimeSource()
        time.now = Date(timeIntervalSince1970: 1_762_050_000)
        let settings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"], durationMinutes: 30, equipmentMode: .standardGym)
        )
        let workout = WorkoutSnapshot(
            name: "Smart Recovery",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: settings.configuration.targetMuscleGroups,
            durationMinutes: settings.configuration.durationMinutes,
            smartSettings: settings
        )
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]
        let recoveryRepo = MockActiveWorkoutRepository()
        let variants = MockSmartDailyVariantRepository()

        let active = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                activeWorkouts: recoveryRepo,
                smartVariants: variants,
                smartEquipmentMode: .standardGym
            )
        )
        await active.load()
        active.beginSession()
        await active.checkpointTask?.value
        let saved = try #require(recoveryRepo.snapshot)
        let resolvedItems = active.items
        active.cleanup()

        workouts.stubbedWorkouts = []
        let restored = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: workout.id,
            time: time,
            recovery: saved,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                activeWorkouts: recoveryRepo,
                smartVariants: variants,
                smartEquipmentMode: .standardGym
            )
        )
        await restored.load()
        #expect(restored.hasStarted)
        #expect(restored.smartConfiguration == settings.configuration)
        #expect(restored.items == resolvedItems)
        restored.cleanup()
    }

    @Test func emptyDailyPlanAndVariantLoadFailureSurfaceErrorsCleanly() async throws {
        let catalog = try exercises()
        let time = ManualWorkoutTimeSource()
        time.now = Date(timeIntervalSince1970: 1_762_050_000)

        let emptySettings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(
                targetMuscleGroups: ["Full Body"],
                durationMinutes: 30,
                equipmentMode: .standardGym,
                excludedRegions: Set(SmartBodyRegion.allCases)
            )
        )
        let emptyWorkout = WorkoutSnapshot(
            name: "Empty Smart",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: emptySettings.configuration.targetMuscleGroups,
            durationMinutes: emptySettings.configuration.durationMinutes,
            smartSettings: emptySettings
        )
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [emptyWorkout]
        let emptyActive = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: emptyWorkout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                smartVariants: MockSmartDailyVariantRepository(),
                smartEquipmentMode: .standardGym
            )
        )
        await emptyActive.load()
        #expect(emptyActive.errorMessage != nil)
        #expect(emptyActive.items.isEmpty)
        #expect(!emptyActive.hasStarted)
        emptyActive.cleanup()

        let normalSettings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"], durationMinutes: 30, equipmentMode: .standardGym)
        )
        let normalWorkout = WorkoutSnapshot(
            name: "Failing Smart",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: normalSettings.configuration.targetMuscleGroups,
            durationMinutes: normalSettings.configuration.durationMinutes,
            smartSettings: normalSettings
        )
        workouts.stubbedWorkouts = [normalWorkout]
        let failingVariants = MockSmartDailyVariantRepository()
        failingVariants.shouldThrow = true
        let failingActive = ActiveWorkoutViewModel(
            workouts: workouts,
            sessions: MockSessionRepository(),
            workoutId: normalWorkout.id,
            time: time,
            integrations: ActiveWorkoutIntegrations(
                exercises: catalog,
                smartVariants: failingVariants,
                smartEquipmentMode: .standardGym
            )
        )
        await failingActive.load()
        #expect(failingActive.errorMessage != nil)
        #expect(!failingActive.hasStarted)
        failingActive.cleanup()
    }

    @Test func existingSmartWorkoutRespectsOpensPreviewFlag() async throws {
        let catalog = try exercises()
        let settings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"], durationMinutes: 45, equipmentMode: .standardGym)
        )
        let workout = WorkoutSnapshot(
            name: "Existing Smart",
            mode: WorkoutMode.smart.rawValue,
            targetMuscleGroups: settings.configuration.targetMuscleGroups,
            durationMinutes: settings.configuration.durationMinutes,
            smartSettings: settings
        )
        let workouts = MockWorkoutRepository()
        workouts.stubbedWorkouts = [workout]

        let editing = SmartSelectionViewModel(
            workouts: workouts,
            exercises: catalog,
            variants: MockSmartDailyVariantRepository(),
            workoutID: workout.id,
            opensPreview: false
        )
        await editing.load()
        #expect(editing.stage == .setup)
        #expect(editing.configuration == settings.configuration)
        #expect(!editing.opensPreview)

        let previewing = SmartSelectionViewModel(
            workouts: workouts,
            exercises: catalog,
            variants: MockSmartDailyVariantRepository(),
            workoutID: workout.id,
            opensPreview: true
        )
        await previewing.load()
        #expect(previewing.stage == .preview)
        #expect(previewing.opensPreview)
    }
}
