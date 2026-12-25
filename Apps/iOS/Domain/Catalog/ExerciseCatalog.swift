import Foundation

nonisolated struct ExerciseCatalog {
    static let primaryMuscles = allMuscles + ["Full Body"]

    static let sessionTargets = primaryMuscles + ["Upper", "Lower"]
    static let filters = ["All"] + primaryMuscles
    static let equipment = ExerciseEquipmentCatalog.values
    static let equipmentFilterGroups = ExerciseEquipmentCatalog.filterGroups

    static let allMuscles = MuscleGroup.allCases.map(\.rawValue)
    static let upperMuscles = ["Chest", "Back", "Shoulders", "Biceps", "Triceps", "Forearms", "Serratus"]
    static let lowerMuscles = ["Quads", "Glutes", "Hamstrings", "Calves", "Hip Flexors", "Adductors"]

    /// Orders exercises by their translated names, using the canonical keys to break ties.
    static func sortedExercises(_ exercises: [ExerciseSnapshot], locale: Locale) -> [ExerciseSnapshot] {
        sortedByDisplayName(exercises, key: \.name, locale: locale) { $0.displayName(locale: locale) }
    }

    /// Resolves an exercise's equipment list to its broad catalog filter category.
    static func equipmentCategory(for equipment: [String]) -> String {
        let items = equipment.isEmpty ? ["None"] : equipment
        if let group = equipmentFilterGroups.first(where: { items.contains(where: $0.equipment.contains) }) {
            return group.key
        }
        if items.contains("None") {
            return "No Equipment"
        }
        return items[0]
    }

    /// Returns the available broad equipment categories for the supplied exercises in display order.
    static func equipmentOptions(for exercises: [ExerciseSnapshot], locale: Locale) -> [String] {
        let present = Set(exercises.map { equipmentCategory(for: $0.equipment) })
        let curated = equipmentFilterGroups.map(\.key).filter { present.contains($0) }
        let remaining = present.subtracting(curated)
        guard !remaining.isEmpty else { return curated }
        return curated + sortedByDisplayName(Array(remaining), key: \.self, locale: locale) {
            CatalogLocalization.label($0, locale: locale)
        }
    }

    private static func sortedByDisplayName<Element>(
        _ values: [Element], key: KeyPath<Element, String>, locale: Locale, displayName: (Element) -> String
    ) -> [Element] {
        let entries = values.map { (value: $0, title: displayName($0)) }
        return entries.sorted { first, second in
            let order = first.title.compare(second.title, options: [.numeric, .caseInsensitive, .widthInsensitive], locale: locale)
            if order == .orderedSame { return first.value[keyPath: key] < second.value[keyPath: key] }
            return order == .orderedAscending
        }.map(\.value)
    }
}
