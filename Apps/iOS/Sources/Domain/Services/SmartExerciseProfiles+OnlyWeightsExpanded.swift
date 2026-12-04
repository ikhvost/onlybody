import Foundation

nonisolated extension SmartExerciseProfiles {
    static let onlyWeightsExpandedEntries: [String: SmartExerciseMetadata] = [
        "Barbell Floor Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Decline Dumbbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Single-Arm Dumbbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Smith Machine Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Incline Machine Chest Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "High-to-Low Cable Fly": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "chest-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Standing Cable Chest Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Squeeze Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Pendlay Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Chest-Supported T-Bar Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Rack Pull": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Supinated Lat Pulldown": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Bent-Over Two-Dumbbell Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine-Assisted Chin-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Machine Pullover": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "pullover",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Single-Arm Kettlebell Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Incline Dumbbell Y-Raise": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "scapular",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Shrug": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shrug",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Shoulder Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Standing Single-Arm Dumbbell Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "Barbell Push Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "Machine Lateral Raise": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shoulder-abduction",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Cable Reverse Fly": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "reverse-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Front Raise": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shoulder-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Front Raise": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shoulder-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Kettlebell Clean and Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "Side-Lying Dumbbell External Rotation": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "external-rotation",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Cable Serratus Punch": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "serratus-punch",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Serratus Punch": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "serratus-punch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Bayesian Cable Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine Biceps Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Dumbbell Preacher Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Spider Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Cable Rope Hammer Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cross-Body Hammer Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine Triceps Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Seated Machine Dip": SmartExerciseMetadata(
            movement: .push, role: .main, family: "dip",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell JM Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Single-Arm Dumbbell Overhead Triceps Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Lying Dumbbell Triceps Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Dumbbell Triceps Kickback": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Triceps Kickback": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Single-Arm Cable Triceps Pushdown": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Wrist Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "wrist-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Reverse Barbell Wrist Curl": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "wrist-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Dumbbell Zottman Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "reverse-curl",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Sumo Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Goblet Box Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Forward Lunge": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Front Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Bulgarian Split Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Reverse Lunge": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Single-Leg Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "knee-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Box Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Walking Lunge": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Kettlebell Goblet Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Thruster": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "thruster",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "Kettlebell Swing": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Pull-Through": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Hip Thrust": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Glute Bridge": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Cable Hip Abduction": SmartExerciseMetadata(
            movement: .abduction, role: .accessory, family: "hip-abduction",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Hang Power Clean": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "olympic-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Stiff-Legged Barbell Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Single-Leg Lying Leg Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Standing Leg Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Kettlebell Romanian Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Hip Adduction": SmartExerciseMetadata(
            movement: .adduction, role: .accessory, family: "hip-adduction",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Cossack Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Standing Cable Hip Flexion": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "hip-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Calf Raise": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Low-to-High Cable Woodchop": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-cable-woodchop",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine Abdominal Crunch": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Landmine Rotation": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-landmine-rotation",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Decline Weighted Sit-Up": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Hanging Toes-to-Bar": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hanging",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Kettlebell Turkish Get-Up": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-turkish-get-up",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .palmSupport, .kneeSupport, .standing]),
        "Kettlebell Windmill": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-windmill",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
    ]
}
