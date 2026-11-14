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
    func matchesExhaustiveSearchForCompactnessAndDuration(minutes: Int) throws {
        let exercises = candidates
        #expect(exercises.allSatisfy { $0.smartMetadata != nil })
        let required = [exercises[0], exercises[1], exercises[4]].map { prescription.movement($0) }
        let config = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: minutes, equipmentMode: .standardGym)
        let actual = SmartDurationFiller().fill(required: required, candidates: exercises, configuration: config)
        let all = combinations(exercises, requiredNames: Set(required.map(\.exercise.name)))
            .filter { $0.count <= duration.maximumExercises(minutes: minutes)
                && prescription.totalSeconds($0) <= duration.maximumSeconds(minutes: minutes) }
        let complete = all.filter { prescription.totalSeconds($0) >= duration.minimumCompleteSeconds(minutes: minutes) }
        let actualSeconds = prescription.totalSeconds(actual)
        if let minimumCount = complete.map(\.count).min() {
            #expect(actual.count == minimumCount)
            let distance = complete.filter { $0.count == minimumCount }
                .map { abs(prescription.totalSeconds($0) - minutes * 60) }.min()
            #expect(abs(actualSeconds - minutes * 60) == distance)
        } else {
            #expect(actualSeconds == all.map { prescription.totalSeconds($0) }.max())
        }
        #expect(actual.allSatisfy { prescription.setRange(for: $0.exercise).contains($0.sets) })
    }

    @Test func fewerExercisesBeatCloserTimeAndAllowanceIsNotATarget() {
        let exercises = candidates
        let required = [exercises[0], exercises[1], exercises[4]].map { prescription.movement($0) }
        let config = SmartWorkoutConfiguration(targetMuscleGroups: ["Full Body"], durationMinutes: 30, equipmentMode: .standardGym)
        let actual = SmartDurationFiller().fill(required: required, candidates: exercises, configuration: config)
        let alternatives = combinations(exercises, requiredNames: Set(required.map(\.exercise.name)))
            .filter { $0.count <= 5 && (1620...2100).contains(prescription.totalSeconds($0)) }
        #expect(alternatives.contains { $0.count > actual.count
            && abs(prescription.totalSeconds($0) - 1800) < abs(prescription.totalSeconds(actual) - 1800) })
        #expect(alternatives.contains { $0.count == actual.count && prescription.totalSeconds($0) > prescription.totalSeconds(actual) })
    }

    private func combinations(_ exercises: [ExerciseSnapshot], requiredNames: Set<String>) -> [[GeneratedMovement]] {
        var choices: [[GeneratedMovement]] = [[]]
        for exercise in exercises {
            let options = prescription.setRange(for: exercise).map { sets in
                var movement = prescription.movement(exercise)
                movement.sets = sets
                return movement
            }
            let added = choices.flatMap { choice in options.map { choice + [$0] } }
            choices = requiredNames.contains(exercise.name) ? added : choices + added
        }
        return choices
    }
}
