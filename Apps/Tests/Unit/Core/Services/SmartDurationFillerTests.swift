import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct SmartDurationFillerTests {
    private let prescription = SmartPrescription()
    private let duration = SmartDurationPolicy()

    private var candidates: [ExerciseSnapshot] {
        [ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads"),
         ExerciseSnapshot(name: "Pull-Ups", primaryMuscle: "Back"),
         ExerciseSnapshot(name: "Pike Push-Ups", primaryMuscle: "Shoulders"),
         ExerciseSnapshot(name: "Split Squats", primaryMuscle: "Quads"),
         ExerciseSnapshot(name: "Reverse Crunch", primaryMuscle: "Core"),
         ExerciseSnapshot(name: "Dead Bug", primaryMuscle: "Core"),
         ExerciseSnapshot(name: "Calf Raises", primaryMuscle: "Calves")]
    }

    @Test(arguments: [15, 30, 45, 60, 90])
    func respectsDurationBoundsSetRangesAndFamilyUniqueness(minutes: Int) {
        let exercises = candidates
        #expect(exercises.allSatisfy { $0.smartMetadata != nil })
        let required = [exercises[0], exercises[1], exercises[4]].map { prescription.movement($0) }
        let config = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: minutes, equipmentMode: .standardGym)
        let actual = SmartDurationFiller().fill(required: required, candidates: exercises, configuration: config)
        let actualSeconds = prescription.totalSeconds(actual)
        #expect(actual.count <= duration.maximumExercises(minutes: minutes))
        #expect(actualSeconds <= duration.maximumSeconds(minutes: minutes))
        #expect(Set(actual.compactMap { $0.exercise.smartMetadata?.family }).count == actual.count)
        #expect(actual.allSatisfy { prescription.setRange(for: $0.exercise).contains($0.sets) })
        #expect(SmartTargetPolicy().gaps(targets: ["Full Body"], exercises: actual.map(\.exercise)).isEmpty)
        if minutes == 30 || minutes == 45 {
            #expect(actualSeconds >= duration.minimumCompleteSeconds(minutes: minutes))
        }
    }

    @Test func balancesAccessoriesDeterministically() {
        let exercises = candidates
        let required = [exercises[0], exercises[1], exercises[4]].map { prescription.movement($0) }
        let config = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 30, equipmentMode: .standardGym)
        let first = SmartDurationFiller().fill(required: required, candidates: exercises, configuration: config)
        let repeated = SmartDurationFiller().fill(required: required, candidates: exercises, configuration: config)
        #expect(first.map(\.exercise.name) == repeated.map(\.exercise.name))
        #expect(first.map(\.sets) == repeated.map(\.sets))
        #expect(first.contains { $0.exercise.smartMetadata?.role == .accessory })
    }
}
