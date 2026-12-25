import Foundation

/// Curated starter workout presets for the OnlyBody catalog.
nonisolated enum StarterProgramCatalog {
    static let programs: [StarterProgram] = [
        StarterProgram(
            id: "no-equipment-home",
            title: .starterNoEquipmentTitle,
            subtitle: .starterNoEquipmentSubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterNoEquipmentTitle,
                    scheduledDays: ["Mon", "Wed", "Fri"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Squats", sets: 3, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Reverse Snow Angels", sets: 3, targetReps: 12, restSeconds: 45),
                        StarterProgramItem(exerciseName: "Reverse Lunges", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Glute Bridge", sets: 3, targetReps: 15, restSeconds: 45),
                        StarterProgramItem(exerciseName: "Plank", sets: 3, targetReps: 30, restSeconds: 45),
                    ]
                ),
            ]
        ),
        StarterProgram(
            id: "full-body-3x",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon", "Wed", "Fri"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Pull-Ups", sets: 3, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Squats", sets: 3, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Pike Push-Ups", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Single-Leg Romanian Deadlift", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Plank", sets: 3, targetReps: 45, restSeconds: 45),
                    ]
                ),
            ]
        ),
        StarterProgram(
            id: "upper-lower",
            title: .starterUpperLowerTitle,
            subtitle: .starterUpperLowerSubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutUpperBody,
                    scheduledDays: ["Mon", "Thu"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Pull-Ups", sets: 3, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Inverted Rows", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Pike Push-Ups", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Dips", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Hollow Body Hold", sets: 3, targetReps: 30, restSeconds: 45),
                    ]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutLowerBody,
                    scheduledDays: ["Tue", "Fri"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Squats", sets: 4, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Bulgarian Split Squats", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Single-Leg Romanian Deadlift", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Single-Leg Glute Bridge", sets: 3, targetReps: 12, restSeconds: 45),
                        StarterProgramItem(exerciseName: "Calf Raises", sets: 3, targetReps: 15, restSeconds: 45),
                        StarterProgramItem(exerciseName: "Dead Bug", sets: 3, targetReps: 12, restSeconds: 45),
                    ]
                ),
            ]
        ),
        StarterProgram(
            id: "push-pull-legs",
            title: .starterPushPullLegsTitle,
            subtitle: .starterPushPullLegsSubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutPush,
                    scheduledDays: ["Mon"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Standard Push-Ups", sets: 4, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Dips", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Pike Push-Ups", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Diamond Push-Ups", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Plank", sets: 3, targetReps: 45, restSeconds: 45),
                    ]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutPull,
                    scheduledDays: ["Wed"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Pull-Ups", sets: 4, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Inverted Rows", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Chin-Ups", sets: 3, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Reverse Snow Angels", sets: 3, targetReps: 12, restSeconds: 45),
                        StarterProgramItem(exerciseName: "Hanging Knee Raises", sets: 3, targetReps: 12, restSeconds: 45),
                    ]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutLegs,
                    scheduledDays: ["Fri"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Squats", sets: 4, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Bulgarian Split Squats", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Single-Leg Romanian Deadlift", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Glute Bridge", sets: 3, targetReps: 15, restSeconds: 45),
                        StarterProgramItem(exerciseName: "Single-Leg Calf Raises", sets: 3, targetReps: 12, restSeconds: 45),
                    ]
                ),
            ]
        ),
    ]
}
