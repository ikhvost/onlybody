import Foundation

/// Curated starter workout presets for the OnlyWeights catalog.
nonisolated enum StarterProgramCatalog {
    static let programs: [StarterProgram] = [
        StarterProgram(
            id: "full-body-3x",
            title: .starterFullBodyTitle,
            subtitle: .starterFullBodySubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterWorkoutFullBody,
                    scheduledDays: ["Mon", "Wed", "Fri"],
                    restSeconds: 90,
                    items: [
                        StarterProgramItem(exerciseName: "Barbell Back Squat", sets: 3, targetReps: 8, restSeconds: 120),
                        StarterProgramItem(exerciseName: "Barbell Bench Press", sets: 3, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Lat Pulldown", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Dumbbell Shoulder Press", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Barbell Romanian Deadlift", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Cable Crunch", sets: 3, targetReps: 12, restSeconds: 60),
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
                    restSeconds: 90,
                    items: [
                        StarterProgramItem(exerciseName: "Barbell Bench Press", sets: 4, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Seated Cable Row", sets: 4, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Dumbbell Shoulder Press", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Lat Pulldown", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Dumbbell Curl", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Cable Triceps Pushdown", sets: 3, targetReps: 12, restSeconds: 60),
                    ]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutLowerBody,
                    scheduledDays: ["Tue", "Fri"],
                    restSeconds: 90,
                    items: [
                        StarterProgramItem(exerciseName: "Barbell Back Squat", sets: 4, targetReps: 8, restSeconds: 120),
                        StarterProgramItem(exerciseName: "Barbell Romanian Deadlift", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Leg Press", sets: 3, targetReps: 12, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Seated Leg Curl", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Standing Calf Raise", sets: 3, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Hanging Knee Raise", sets: 3, targetReps: 12, restSeconds: 60),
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
                    restSeconds: 90,
                    items: [
                        StarterProgramItem(exerciseName: "Barbell Bench Press", sets: 4, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Incline Dumbbell Press", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Dumbbell Shoulder Press", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Dumbbell Lateral Raise", sets: 3, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Cable Triceps Pushdown", sets: 3, targetReps: 12, restSeconds: 60),
                    ]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutPull,
                    scheduledDays: ["Wed"],
                    restSeconds: 90,
                    items: [
                        StarterProgramItem(exerciseName: "Lat Pulldown", sets: 4, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Barbell Bent-Over Row", sets: 3, targetReps: 8, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Seated Cable Row", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Cable Face Pull", sets: 3, targetReps: 15, restSeconds: 60),
                        StarterProgramItem(exerciseName: "EZ-Bar Curl", sets: 3, targetReps: 12, restSeconds: 60),
                    ]
                ),
                StarterProgramWorkout(
                    name: .starterWorkoutLegs,
                    scheduledDays: ["Fri"],
                    restSeconds: 90,
                    items: [
                        StarterProgramItem(exerciseName: "Barbell Back Squat", sets: 4, targetReps: 8, restSeconds: 120),
                        StarterProgramItem(exerciseName: "Barbell Romanian Deadlift", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Dumbbell Bulgarian Split Squat", sets: 3, targetReps: 10, restSeconds: 90),
                        StarterProgramItem(exerciseName: "Seated Leg Curl", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Standing Calf Raise", sets: 3, targetReps: 15, restSeconds: 60),
                    ]
                ),
            ]
        ),
        StarterProgram(
            id: "dumbbells-only",
            title: .starterDumbbellsTitle,
            subtitle: .starterDumbbellsSubtitle,
            workouts: [
                StarterProgramWorkout(
                    name: .starterDumbbellsTitle,
                    scheduledDays: ["Mon", "Wed", "Fri"],
                    restSeconds: 60,
                    items: [
                        StarterProgramItem(exerciseName: "Dumbbell Goblet Squat", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Dumbbell Floor Press", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Bent-Over Two-Dumbbell Row", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Dumbbell Shoulder Press", sets: 3, targetReps: 10, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Dumbbell Romanian Deadlift", sets: 3, targetReps: 12, restSeconds: 60),
                        StarterProgramItem(exerciseName: "Weighted Crunch", sets: 3, targetReps: 15, restSeconds: 45),
                    ]
                ),
            ]
        ),
    ]
}
