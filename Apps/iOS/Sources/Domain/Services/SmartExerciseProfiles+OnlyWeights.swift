import Foundation

nonisolated extension SmartExerciseProfiles {
    static let onlyWeightsBaseEntries: [String: SmartExerciseMetadata] = [
        "Barbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Incline Dumbbell Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Lat Pulldown": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Seated Cable Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Dumbbell Shoulder Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Dumbbell Lateral Raise": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shoulder-abduction",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Face Pull": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "scapular",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Triceps Pushdown": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Back Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Leg Press": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Romanian Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Leg Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "knee-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Seated Leg Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Standing Calf Raise": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Crunch": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.kneeSupport]),
        "Incline Barbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Dumbbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Dumbbell Fly": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "chest-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Chest Fly": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "chest-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine Chest Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Pec Deck Fly": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "chest-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Bent-Over Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "One-Arm Dumbbell Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.palmSupport, .kneeSupport, .standing]),
        "Chest-Supported Dumbbell Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Straight-Arm Cable Pulldown": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "pullover",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Weighted Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Weighted Chin-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Barbell Overhead Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "Arnold Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Cable Lateral Raise": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shoulder-abduction",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Reverse Fly": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "reverse-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "EZ-Bar Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Hammer Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Incline Dumbbell Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Cable Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Overhead Cable Triceps Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "EZ-Bar Skull Crusher": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Close-Grip Barbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Weighted Dips": SmartExerciseMetadata(
            movement: .push, role: .main, family: "dip",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Front Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Sumo Barbell Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Goblet Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Bulgarian Split Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Reverse Lunge": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Walking Lunge": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Step-Up": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Romanian Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Hip Thrust": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Hack Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Lying Leg Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Hip Abduction Machine": SmartExerciseMetadata(
            movement: .abduction, role: .accessory, family: "hip-abduction",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Hip Adduction Machine": SmartExerciseMetadata(
            movement: .adduction, role: .accessory, family: "hip-adduction",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Seated Calf Raise": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-seated",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Hanging Knee Raise": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hanging",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Hanging Leg Raise": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hanging",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Ab Wheel Rollout": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-ab-wheel-rollout",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.kneeSupport]),
        "Cable Woodchop": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-cable-woodchop",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Barbell Upright Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "upright-row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Floor Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Decline Barbell Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Incline Dumbbell Fly": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "chest-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Low-to-High Cable Fly": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "chest-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Incline Bench Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "chest-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Neutral-Grip Lat Pulldown": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Single-Arm Cable Lat Pulldown": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Single-Arm Cable Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Landmine Row": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Machine-Assisted Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Dumbbell Pullover": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "pullover",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Weighted 45-Degree Back Extension": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Machine Shoulder Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead]),
        "Half-Kneeling Landmine Press": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.kneeSupport, .overhead]),
        "Reverse Pec Deck": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "reverse-fly",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "EZ-Bar Preacher Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Concentration Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Reverse EZ-Bar Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "reverse-curl",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Two-Hand Dumbbell Overhead Triceps Extension": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.overhead, .standing]),
        "Machine-Assisted Dips": SmartExerciseMetadata(
            movement: .push, role: .main, family: "dip",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Double-Dumbbell Front Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Split Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Lateral Lunge": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Smith Machine Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Belt Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Pendulum Squat": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Single-Leg Press": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Trap Bar Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Single-Leg Dumbbell Romanian Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Barbell Good Morning": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Cable Glute Kickback": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "hip-kickback",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Hip Thrust": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Hip Thrust Machine": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Single-Leg Seated Leg Curl": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Glute-Ham Raise": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Leg Press Calf Raise": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Single-Leg Dumbbell Calf Raise": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Dumbbell Shrug": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "shrug",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Pallof Press": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-pallof-press",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: [.standing]),
        "Weighted Crunch": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
        "Captain Chair Knee Raise": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hanging",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 20, transitionSeconds: 20, loads: []),
    ]
}
