/// Equipment available in the OnlyBody catalog.
nonisolated enum ExerciseEquipmentCatalog {
    static let values = [
        "None",
        "Wall",
        "Stable Support",
        "Elevated Surface",
        "Pull-up Bar",
        "Dip Bar",
        "Low Bar",
        "Towel",
        "Fixed Ankle Support",
        "Exercise Sliders",
        "Gymnastic Rings",
        "Neutral-Grip Pull-up Bar",
        "Suspension Trainer",
        "Ab Wheel",
    ]

    static let filterGroups: [EquipmentFilterGroup] = [
        EquipmentFilterGroup(key: "No Equipment", equipment: ["None"]),
        EquipmentFilterGroup(key: "Bars & Rings", equipment: [
            "Pull-up Bar", "Low Bar", "Dip Bar", "Neutral-Grip Pull-up Bar", "Gymnastic Rings", "Suspension Trainer",
        ]),
        EquipmentFilterGroup(key: "Supports & Props", equipment: [
            "Elevated Surface", "Wall", "Stable Support", "Fixed Ankle Support", "Towel", "Exercise Sliders", "Ab Wheel",
        ]),
    ]
}
