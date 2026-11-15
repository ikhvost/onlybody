import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct SmartWorkoutRerollerTests {
    private func catalog() throws -> [ExerciseSnapshot] {
        try BundledExerciseCatalog.load(from: #require(Bundle.main.url(forResource: "default", withExtension: "store")))
    }

    @Test func rerollChangesMainExercisesAndIsReproducible() throws {
        let exercises = try catalog()
        let configuration = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 30, equipmentMode: .standardGym)
        let initial = SmartSelectionGenerator().plan(configuration: configuration, from: exercises)
        let reroller = SmartWorkoutReroller()
        let result = try #require(reroller.reroll(configuration: configuration, exercises: exercises, currentItems: initial.items, seed: 42))
        let repeated = try #require(reroller.reroll(configuration: configuration, exercises: exercises.reversed(),
                                                  currentItems: initial.items, seed: 42))
        #expect(result.movements.map(\.exercise.name) == repeated.movements.map(\.exercise.name))
        #expect(result.movements.map(\.sets) == repeated.movements.map(\.sets))
        #expect(Set(result.movements.map(\.exercise.name)) != Set(initial.movements.map(\.exercise.name)))
        let initialMain = Set(initial.movements.filter { $0.exercise.smartMetadata?.role == .main }.map(\.exercise.name))
        let resultMain = Set(result.movements.filter { $0.exercise.smartMetadata?.role == .main }.map(\.exercise.name))
        #expect(initialMain != resultMain)
        #expect(SmartPlanAssessment(configuration: configuration, items: result.items).status != .unavailable)
    }

    @Test func constrainedRerollsNeverRelaxTheConditions() throws {
        let exercises = try catalog()
        let configuration = SmartWorkoutConfiguration(targetMuscleGroups: ["Chest"], durationMinutes: 30,
            equipmentMode: .confirmed, excludedLoads: [.jumping, .overhead], excludedRegions: [.knee])
        let initial = SmartSelectionGenerator().plan(configuration: configuration, from: exercises)
        if let result = SmartWorkoutReroller().reroll(configuration: configuration, exercises: exercises, currentItems: initial.items, seed: 9) {
            #expect(result.uncoveredNeeds.isEmpty)
            #expect(result.movements.allSatisfy { SmartSelectionGenerator().isEligible($0.exercise, configuration: configuration) })
            #expect(result.estimatedSeconds <= SmartDurationPolicy().maximumSeconds(minutes: 30))
        }
        let impossible = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], excludedRegions: Set(SmartBodyRegion.allCases))
        #expect(SmartWorkoutReroller().reroll(configuration: impossible, exercises: exercises, currentItems: initial.items, seed: 9) == nil)
    }

    @Test func sameExerciseWithDifferentSetsIsNotANewVariant() throws {
        let exercise = try #require(try catalog().first { $0.smartMetadata?.role == .main && !$0.primaryMuscles.isEmpty })
        let configuration = SmartWorkoutConfiguration(targetMuscleGroups: [try #require(exercise.primaryMuscles.first)],
                                                       durationMinutes: 30, equipmentMode: .standardGym)
        let current = [WorkoutItemSnapshot(sets: 99, exercise: exercise)]
        #expect(SmartWorkoutReroller().reroll(configuration: configuration, exercises: [exercise], currentItems: current, seed: 1) == nil)
    }
}
