import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SmartSelectionGeneratorTests {
    private func catalog() throws -> [ExerciseSnapshot] {
        try TestCatalogCache.exercises()
    }

    @Test func repetitionProfilesLeaveFullCatalogIntact() throws {
        let exercises = try catalog()
        let nonRepetitions: Set<String> = ["Plank", "Side Plank", "Hollow Body Hold", "Wall Sit", "Short-Lever Copenhagen Plank",
            "Knee Side Plank", "Kneeling Plank", "Reverse Plank", "Wall Handstand Hold", "Flexed-Arm Hang",
            "Dead Hang", "Active Hang", "Towel Hang", "Dumbbell Farmer Carry", "Dumbbell Suitcase Carry"]
        #expect(Set(exercises.filter { $0.smartMetadata == nil }.map(\.name)) == Set(exercises.map(\.name)).intersection(nonRepetitions))
        for exercise in exercises where !nonRepetitions.contains(exercise.name) {
            let profile = try #require(exercise.smartMetadata)
            #expect(!profile.family.isEmpty)
            #expect(profile.repetitionSeconds > 0)
        }
    }

    @Test func selectionRespectsTimeEquipmentLoadsAndPrimaryTargets() throws {
        let exercises = try catalog()
        let generator = SmartSelectionGenerator()
        for minutes in [15, 30, 45, 60, 90] {
            for target in ExerciseCatalog.sessionTargets {
                let configuration = SmartWorkoutConfiguration(targetMuscleGroups: [target], durationMinutes: minutes,
                    equipmentMode: .confirmed, excludedLoads: [.jumping, .overhead])
                let plan = generator.plan(configuration: configuration, from: exercises)
                #expect(plan.estimatedSeconds <= SmartDurationPolicy().maximumSeconds(minutes: minutes))
                #expect(Set(plan.movements.compactMap { $0.exercise.smartMetadata?.family }).count == plan.movements.count)
                #expect(plan.movements.allSatisfy { generator.isEligible($0.exercise, configuration: configuration) })
                if ExerciseCatalog.allMuscles.contains(target) {
                    #expect(plan.movements.allSatisfy { $0.exercise.primaryMuscles.contains(target) })
                }
                let roles = plan.movements.map { $0.exercise.smartMetadata?.role == .main ? 0 : 1 }
                #expect(roles == roles.sorted())
            }
        }
    }

    @Test func selectionDoesNotDependOnCatalogOrderAndPreservesMainExercises() throws {
        let exercises = try catalog()
        let configuration = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 60,
            equipmentMode: .standardGym)
        let generator = SmartSelectionGenerator()
        let first = generator.plan(configuration: configuration, from: exercises)
        let reversed = generator.plan(configuration: configuration, from: exercises.reversed())
        #expect(first.movements.map(\.exercise.name) == reversed.movements.map(\.exercise.name))
        let anchors = first.movements.filter { $0.exercise.smartMetadata?.role == .main }.map(\.exercise.name)
        let next = generator.plan(configuration: configuration, from: exercises,
            context: SmartGenerationContext(mainExerciseNames: anchors, previousExerciseNames: first.movements.map(\.exercise.name), variationSeed: 532))
        #expect(next.movements.filter { $0.exercise.smartMetadata?.role == .main }.map(\.exercise.name) == anchors)
    }

    @Test func regionRestrictionsNeverFallbackToExcludedExercises() throws {
        let exercises = try catalog()
        let configuration = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], excludedRegions: Set(SmartBodyRegion.allCases))
        let result = SmartSelectionGenerator().plan(configuration: configuration, from: exercises)
        #expect(result.movements.isEmpty)
        #expect(!result.canStart)
        #expect(Set(result.uncoveredNeeds) == ["Upper", "Lower", "Core", "variety"])
    }

    @Test func prescriptionsUseSharedDefaultsForMainAndAccessoryMovements() throws {
        let exercises = try catalog()
        let main = try #require(exercises.first { $0.smartMetadata?.role == .main })
        let accessory = try #require(exercises.first { $0.smartMetadata?.role == .accessory })
        let prescription = SmartPrescription()
        let first = prescription.movement(main)
        let second = prescription.movement(accessory)
        #expect(first.sets == 3 && first.reps == 10 && first.restSeconds == 90)
        #expect(second.sets == 2 && second.reps == 12 && second.restSeconds == 60)
        #expect(prescription.setRange(for: main) == 3...4)
        #expect(prescription.setRange(for: accessory) == 2...3)
    }

    @Test func executionOrderPlacesBilateralMainsBeforeUnilateralMainsAndCoreLast() throws {
        let exercises = try catalog()
        let generator = SmartSelectionGenerator()
        for targets in [["Full Body"], ["Upper"], ["Lower"]] {
            let configuration = SmartWorkoutConfiguration(targetMuscleGroups: targets, durationMinutes: 45, equipmentMode: .standardGym)
            let plan = generator.plan(configuration: configuration, from: exercises,
                                      context: SmartGenerationContext(variationSeed: 123, variesMainExercises: true))
            let tiers = plan.movements.map { movement -> Int in
                guard let metadata = movement.exercise.smartMetadata else { return 4 }
                if metadata.role == .main { return metadata.repetitionRule == .total ? 0 : 1 }
                if metadata.movement == .core { return 3 }
                if metadata.movement == .locomotion { return 4 }
                return 2
            }
            #expect(tiers == tiers.sorted())
        }
    }

    @Test func fullBodyCrossRegionExercisesDoNotLeakIntoFocusedTargets() throws {
        let exercises = try catalog()
        let generator = SmartSelectionGenerator()
        for targets in [["Upper"], ["Lower"], ["Chest"], ["Quads"]] {
            let configuration = SmartWorkoutConfiguration(targetMuscleGroups: targets, durationMinutes: 60, equipmentMode: .standardGym)
            let plan = generator.plan(configuration: configuration, from: exercises,
                                      context: SmartGenerationContext(variationSeed: 99, variesMainExercises: true))
            let allowedMuscles = SmartTargetPolicy().muscles(for: targets)
            for movement in plan.movements where movement.exercise.muscleProfile.isFullBody {
                #expect(movement.exercise.smartMetadata?.movement != .locomotion)
                #expect(Set(movement.exercise.primaryMuscles).isSubset(of: allowedMuscles))
            }
        }
    }

    @Test func movementBalanceCoversPushPullLowerAndCoreWhenAvailable() throws {
        let exercises = try catalog()
        let generator = SmartSelectionGenerator()
        let fullBody = generator.plan(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 45, equipmentMode: .standardGym),
            from: exercises,
            context: SmartGenerationContext(variationSeed: 77, variesMainExercises: true)
        )
        let fullBodyMainMovements = Set(fullBody.movements.filter { $0.exercise.smartMetadata?.role == .main }
            .compactMap { $0.exercise.smartMetadata?.movement })
        #expect(fullBodyMainMovements.contains(.push))
        #expect(fullBodyMainMovements.contains(.pull))
        #expect(!fullBodyMainMovements.isDisjoint(with: [.squat, .hinge]))
        #expect(fullBody.movements.contains { $0.exercise.smartMetadata?.movement == .core })

        let upper = generator.plan(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Upper"], durationMinutes: 45, equipmentMode: .standardGym),
            from: exercises,
            context: SmartGenerationContext(variationSeed: 77, variesMainExercises: true)
        )
        let upperMovements = Set(upper.movements.compactMap { $0.exercise.smartMetadata?.movement })
        #expect(upperMovements.contains(.push))
        #expect(upperMovements.contains(.pull))

        let lower = generator.plan(
            configuration: SmartWorkoutConfiguration(targetMuscleGroups: ["Lower"], durationMinutes: 45, equipmentMode: .standardGym),
            from: exercises,
            context: SmartGenerationContext(variationSeed: 77, variesMainExercises: true)
        )
        let lowerMovements = Set(lower.movements.compactMap { $0.exercise.smartMetadata?.movement })
        #expect(lowerMovements.contains(.squat))
        #expect(lowerMovements.contains(.hinge))
    }

    @Test func unilateralTimeIncludesBothSidesAndClockUsesLocalCivilDate() throws {
        let unilateral = try #require(try catalog().first { $0.smartMetadata?.repetitionRule == .perSide })
        let metadata = try #require(unilateral.smartMetadata)
        let movement = GeneratedMovement(exercise: unilateral, sets: 2, reps: 10, restSeconds: 60)
        #expect(SmartPrescription().seconds(movement) == metadata.setupSeconds + metadata.transitionSeconds + 2 * (20 * metadata.repetitionSeconds + 60))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: -5 * 3600))
        let date = Date(timeIntervalSince1970: 1_762_041_600)
        let western = SmartPlanningClock(calendar: calendar).localDay(at: date)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 9 * 3600))
        #expect(SmartPlanningClock(calendar: calendar).localDay(at: date) != western)
    }
}
