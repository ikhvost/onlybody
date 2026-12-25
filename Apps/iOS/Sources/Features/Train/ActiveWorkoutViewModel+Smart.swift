import Foundation

extension ActiveWorkoutViewModel {
    func resolveSmartDailyWorkoutIfNeeded(_ workout: WorkoutSnapshot) async throws -> WorkoutSnapshot {
        guard workout.mode == WorkoutMode.smart.rawValue,
              let smartVariants = integrations.smartVariants,
              let exercisesRepository = integrations.exercises else {
            return workout
        }
        if let settings = workout.smartSettings {
            let catalog = try await exercisesRepository.allExercises()
            let daily = try await SmartDailyPlanner(variants: smartVariants).resolve(
                workout: workout,
                settings: settings,
                exercises: catalog,
                date: time.now
            )
            var resolved = workout
            resolved.items = daily.items
            return resolved
        }
        // `WorkoutSnapshot.mode` defaults to `"smart"`, so keep pre-populated items on legacy fixtures untouched.
        guard workout.items.isEmpty else { return workout }
        let catalog = try await exercisesRepository.allExercises()
        let settings = SmartWorkoutSettings(
            configuration: SmartWorkoutConfiguration(
                targetMuscleGroups: workout.targetMuscleGroups,
                durationMinutes: workout.durationMinutes ?? 30,
                equipmentMode: integrations.smartEquipmentMode
            )
        )
        let daily = try await SmartDailyPlanner(variants: smartVariants).resolve(
            workout: workout,
            settings: settings,
            exercises: catalog,
            date: time.now
        )
        var resolved = workout
        resolved.smartSettings = settings
        resolved.items = daily.items
        return resolved
    }
}
