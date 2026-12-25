import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct WorkoutMuscleSummaryTests {
    @Test func countsMultiplePrimaryGroupsAndRepeatedExercisesWithoutDoubleCountingSecondary() {
        let arms = ExerciseSnapshot(name: "Fixture arms", primaryMuscle: "Arms", secondaryMuscles: ["Chest", "Chest", "Biceps"])
        let chest = ExerciseSnapshot(name: "Fixture chest", primaryMuscle: "Chest", secondaryMuscles: ["Core"])
        let items = [WorkoutItemSnapshot(sets: 3, exercise: arms), WorkoutItemSnapshot(sets: 2, exercise: arms),
                     WorkoutItemSnapshot(sets: 5, exercise: chest), WorkoutItemSnapshot(sets: 2)]
        let result = WorkoutMuscleSummaryCalculator().calculate(items: items)
        #expect(result.totalSets == 12)
        #expect(result.missingExercises == 1)
        #expect(result.ranked.count == 4)
        #expect(result.ranked.allSatisfy { $0.sets == 5 })
        #expect(Set(result.focus) == Set(["Biceps", "Triceps", "Forearms", "Chest"]))
        #expect(result.secondary == ["Core"])
        #expect(result.diagram.primary.count == 4)
    }

    @Test func emptyOrNonpositiveSetsDoNotInventFocus() {
        let calculator = WorkoutMuscleSummaryCalculator()
        #expect(calculator.calculate(items: []).ranked.isEmpty)
        let item = WorkoutItemSnapshot(sets: 0, exercise: ExerciseSnapshot(name: "Fixture", primaryMuscle: "Chest"))
        #expect(calculator.calculate(items: [item]).focus.isEmpty)
    }

    @Test func volumeThresholdIncludesHalfAndSupportingRolesStayBlue() {
        let items = [
            WorkoutItemSnapshot(sets: 8, exercise: ExerciseSnapshot(name: "Fixture chest", primaryMuscle: "Chest", secondaryMuscles: ["Triceps"])),
            WorkoutItemSnapshot(sets: 4, exercise: ExerciseSnapshot(name: "Fixture back", primaryMuscle: "Back", secondaryMuscles: ["Biceps"])),
            WorkoutItemSnapshot(sets: 3, exercise: ExerciseSnapshot(name: "Fixture legs", primaryMuscle: "Quads", secondaryMuscles: ["Chest"]))
        ]
        let summary = WorkoutMuscleSummaryCalculator().calculate(items: items)
        #expect(Set(summary.higherVolume) == ["Chest", "Back"])
        #expect(Set(summary.lowerVolume) == ["Quads", "Triceps", "Biceps"])
        #expect(Set(summary.diagram.primary) == [.chest, .back])
        #expect(!summary.diagram.secondary.contains(.chest))
    }

    @Test func oddMaximumRoundsUpAndNonpositiveSetsDoNotHighlightSupportingMuscles() {
        let items = [
            WorkoutItemSnapshot(sets: 5, exercise: ExerciseSnapshot(name: "Fixture chest", primaryMuscle: "Chest")),
            WorkoutItemSnapshot(sets: 2, exercise: ExerciseSnapshot(name: "Fixture back", primaryMuscle: "Back")),
            WorkoutItemSnapshot(sets: 0, exercise: ExerciseSnapshot(name: "Fixture zero", primaryMuscle: "Quads", secondaryMuscles: ["Glutes"])),
            WorkoutItemSnapshot(sets: -1, exercise: ExerciseSnapshot(name: "Fixture negative", primaryMuscle: "Core", secondaryMuscles: ["Shoulders"])),
            WorkoutItemSnapshot(sets: 0), WorkoutItemSnapshot(sets: 2)
        ]
        let summary = WorkoutMuscleSummaryCalculator().calculate(items: items)
        #expect(summary.higherVolume == ["Chest"])
        #expect(summary.lowerVolume == ["Back"])
        #expect(summary.missingExercises == 1)
        #expect(summary.totalSets == 9)
    }
}
