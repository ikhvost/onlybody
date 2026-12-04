import Foundation

nonisolated struct ExerciseCatalog {
    static let primaryMuscles = allMuscles + ["Full Body"]

    static let sessionTargets = primaryMuscles + ["Upper", "Lower"]
    static let filters = ["All"] + primaryMuscles
    static let equipment = ExerciseEquipmentCatalog.values

    static let allMuscles = MuscleGroup.allCases.map(\.rawValue)
    static let upperMuscles = ["Chest", "Back", "Shoulders", "Biceps", "Triceps", "Forearms", "Serratus"]
    static let lowerMuscles = ["Quads", "Glutes", "Hamstrings", "Calves", "Hip Flexors", "Adductors"]

    /// Orders exercises by their translated names, using the canonical keys to break ties.
    static func sortedExercises(_ exercises: [ExerciseSnapshot], locale: Locale) -> [ExerciseSnapshot] {
        sortedByDisplayName(exercises, key: \.name, locale: locale) { $0.displayName(locale: locale) }
    }

    /// Returns the available equipment filters, including the no-equipment choice when applicable.
    static func equipmentOptions(for exercises: [ExerciseSnapshot], locale: Locale) -> [String] {
        let names = Set(exercises.flatMap { $0.equipment.isEmpty ? ["None"] : $0.equipment })
        return sortedByDisplayName(Array(names), key: \.self, locale: locale) { CatalogLocalization.label($0, locale: locale) }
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
