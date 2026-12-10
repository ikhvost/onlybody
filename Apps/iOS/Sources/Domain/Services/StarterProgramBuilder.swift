import Foundation

/// Converts a starter program preset into detached editable manual workouts.
nonisolated struct StarterProgramBuilder: Sendable {
    func buildWorkouts(
        from program: StarterProgram,
        exercises: [ExerciseSnapshot],
        locale: Locale
    ) throws -> [WorkoutSnapshot] {
        guard !program.workouts.isEmpty else {
            throw StarterProgramError.emptyProgram
        }
        let catalog = Dictionary(exercises.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        var missing: [String] = []
        var built: [WorkoutSnapshot] = []

        for template in program.workouts {
            guard !template.items.isEmpty else {
                throw StarterProgramError.emptyProgram
            }
            var items: [WorkoutItemSnapshot] = []
            for (index, item) in template.items.enumerated() {
                guard let exercise = catalog[item.exerciseName] else {
                    missing.append(item.exerciseName)
                    continue
                }
                items.append(WorkoutItemSnapshot(
                    order: index,
                    sets: item.sets,
                    targetReps: item.targetReps,
                    restSeconds: item.restSeconds,
                    exercise: exercise
                ))
            }
            built.append(WorkoutSnapshot(
                name: locale.string(template.name),
                mode: WorkoutMode.manual.rawValue,
                targetMuscleGroups: [],
                scheduledDays: template.scheduledDays,
                durationMinutes: nil,
                restSeconds: template.restSeconds,
                smartSettings: nil,
                items: items
            ))
        }

        if !missing.isEmpty {
            throw StarterProgramError.missingExercises(missing)
        }
        return built
    }
}
