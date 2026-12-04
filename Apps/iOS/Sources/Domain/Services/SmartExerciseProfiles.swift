import Foundation

/// Selection-only profiles. Does not change the exercise catalog or persisted exercise records.
/// Holds and carries remain available in the library; v1 selects repetition-based movements only.
nonisolated enum SmartExerciseProfiles {
    static let entries: [String: SmartExerciseMetadata] = onlyBodyEntries
        .merging(onlyWeightsBaseEntries) { first, _ in first }
        .merging(onlyWeightsExpandedEntries) { first, _ in first }

    static let onlyBodyEntries: [String: SmartExerciseMetadata] = [
        "Wall Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .standing]),
        "Incline Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Knee Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .kneeSupport]),
        "Standard Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Decline Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Archer Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Superman": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "back-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Prone Y Raises": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "scapular",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Reverse Snow Angels": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "scapular",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Inverted Rows": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Foot-Assisted Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Negative Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Chin-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Archer Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Pike Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .overhead]),
        "Feet-Elevated Pike Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .overhead]),
        "Wall Handstand Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "overhead-press",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .overhead]),
        "Foot-Assisted Dips": SmartExerciseMetadata(
            movement: .push, role: .main, family: "dip",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Diamond Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Dips": SmartExerciseMetadata(
            movement: .push, role: .main, family: "dip",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Dead Bug": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-dead-bug",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Reverse Crunch": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Hanging Leg Raises": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hanging",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Assisted Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Split Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Reverse Lunges": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Step-Ups": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Bulgarian Split Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Assisted Pistol Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Cossack Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Pistol Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Glute Bridge": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Side-Lying Hip Abduction": SmartExerciseMetadata(
            movement: .abduction, role: .accessory, family: "hip-abduction",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Single-Leg Glute Bridge": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Single-Leg Hip Thrusts": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Single-Leg Romanian Deadlift": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Hamstring Walkouts": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Sliding Leg Curls": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Nordic Curls": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.kneeSupport]),
        "Calf Raises": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Single-Leg Calf Raises": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Walking Jacks": SmartExerciseMetadata(
            movement: .locomotion, role: .accessory, family: "locomotion",
            repetitionRule: .fullCycle, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Jumping Jacks": SmartExerciseMetadata(
            movement: .locomotion, role: .accessory, family: "locomotion",
            repetitionRule: .fullCycle, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.jumping, .standing]),
        "Mountain Climbers": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-mountain-climbers",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Burpees": SmartExerciseMetadata(
            movement: .locomotion, role: .accessory, family: "locomotion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.jumping, .palmSupport, .standing]),
        "Scapular Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .accessory, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Scapular Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .accessory, family: "scapular",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Close-Grip Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Bird Dog": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-bird-dog",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .kneeSupport]),
        "Bicycle Crunches": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Flutter Kicks": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-leg-raise",
            repetitionRule: .fullCycle, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Hanging Knee Raises": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hanging",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Lateral Lunges": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Jump Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.jumping, .standing]),
        "Donkey Kicks": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "hip-kickback",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .kneeSupport]),
        "Fire Hydrants": SmartExerciseMetadata(
            movement: .abduction, role: .accessory, family: "hip-abduction",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .kneeSupport]),
        "Bear Crawl": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-bear-crawl",
            repetitionRule: .fullCycle, repetitionSeconds: 6, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "High Knees": SmartExerciseMetadata(
            movement: .locomotion, role: .accessory, family: "locomotion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.jumping, .standing]),
        "Bent-Knee Calf Raises": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-seated",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Wide Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Hand-Release Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Ring Push-Ups": SmartExerciseMetadata(
            movement: .push, role: .main, family: "push-up",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Bar Bodyweight Triceps Extensions": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "elbow-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Neutral-Grip Pull-Ups": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "vertical-pull",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.overhead]),
        "Bent-Knee Inverted Rows": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Feet-Elevated Inverted Rows": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Ring Rows": SmartExerciseMetadata(
            movement: .pull, role: .main, family: "row",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Ring Biceps Curls": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "elbow-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Bodyweight Box Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Heel-Elevated Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Walking Lunges": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Front-Foot-Elevated Split Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Lateral Step-Ups": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "lunge",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Bodyweight Good Mornings": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-hinge",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Skater Squats": SmartExerciseMetadata(
            movement: .squat, role: .main, family: "squat",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Reverse Nordic Curls": SmartExerciseMetadata(
            movement: .extension, role: .accessory, family: "knee-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.kneeSupport]),
        "Bodyweight Hip Thrusts": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Long-Lever Glute Bridge": SmartExerciseMetadata(
            movement: .hinge, role: .main, family: "hip-extension",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Single-Leg Sliding Leg Curls": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Hand-Assisted Nordic Curls": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport, .kneeSupport]),
        "Suspension Hamstring Curls": SmartExerciseMetadata(
            movement: .curl, role: .accessory, family: "knee-flexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Single-Leg Calf Raises on a Step": SmartExerciseMetadata(
            movement: .calf, role: .accessory, family: "calf-standing",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Wall Tibialis Raises": SmartExerciseMetadata(
            movement: .raise, role: .accessory, family: "ankle-dorsiflexion",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.standing]),
        "Crunches": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-crunch",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Lying Leg Raises": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-leg-raise",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
        "Side Plank Hip Lifts": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-plank",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Plank Shoulder Taps": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-plank",
            repetitionRule: .perSide, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Plank Up-Downs": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-plank",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: [.palmSupport]),
        "Hollow Body Rocks": SmartExerciseMetadata(
            movement: .core, role: .accessory, family: "core-hollow-body-rocks",
            repetitionRule: .total, repetitionSeconds: 3, setupSeconds: 10, transitionSeconds: 20, loads: []),
    ]
}
