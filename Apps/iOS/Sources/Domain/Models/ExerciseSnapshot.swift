import Foundation

/// A detached value that never exposes a persistence context.
nonisolated struct ExerciseSnapshot: Identifiable, Sendable, Equatable, Codable {
    var id: UUID = UUID()
    var name: String = ""
    var primaryMuscle: String = ""
    var secondaryMuscles: [String] = []
    var equipment: [String] = []
    // Retained only for old-store round trips; generation ignores this legacy preference.
    var frequencyPreference: String = ExerciseFrequency.normal.rawValue

    /// Translated display only; `name` remains the catalog and persistence key.
    func displayName(locale: Locale) -> String {
        CatalogLocalization.exercise(name, locale: locale)
    }

    func matchesSearch(_ query: String, locale: Locale) -> Bool {
        if query.isEmpty
            || displayName(locale: locale).localizedStandardContains(query)
            || name.localizedStandardContains(query) {
            return true
        }
        return equipment.contains { item in
            item != "None" && (
                item.localizedStandardContains(query)
                || CatalogLocalization.label(item, locale: locale).localizedStandardContains(query)
            )
        }
    }

    func supportingMuscleLabel(locale: Locale) -> String {
        supportingMuscles.isEmpty ? CatalogLocalization.label("None", locale: locale)
            : supportingMuscles.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", ")
    }

    var muscleProfile: ExerciseMuscleProfile {
        ExerciseMuscleCatalog.profiles[name] ?? ExerciseMuscleProfile(
            primary: primaryMuscle == "Full Body" ? [] : Self.expandedLegacyGroups([primaryMuscle]),
            secondary: Self.expandedLegacyGroups(secondaryMuscles),
            isFullBody: primaryMuscle == "Full Body")
    }

    var primaryMuscles: [String] { muscleProfile.primary }
    var supportingMuscles: [String] { muscleProfile.secondary.filter { !primaryMuscles.contains($0) } }
    func primaryMuscleLabel(locale: Locale) -> String {
        primaryMuscles.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", ")
    }

    func matchesMuscleFilter(_ filter: String) -> Bool {
        filter == "All" || primaryMuscles.contains(filter) || (filter == "Full Body" && muscleProfile.isFullBody)
    }

    func matchesEquipmentFilter(_ filter: String?) -> Bool {
        guard let filter else { return true }
        return ExerciseCatalog.equipmentCategory(for: equipment) == filter
    }

    private static func expandedLegacyGroups(_ groups: [String]) -> [String] {
        groups.flatMap { $0 == "Arms" ? ["Biceps", "Triceps", "Forearms"] : [$0] }
    }

    var smartMetadata: SmartExerciseMetadata? { SmartExerciseProfiles.entries[name] }
    var measurement: ExerciseMeasurement { ExerciseMeasurement.forExercise(name) }
    var isTimed: Bool { measurement == .seconds }

    func equipmentLabel(locale: Locale) -> String {
        equipment.isEmpty ? CatalogLocalization.label("None", locale: locale)
            : equipment.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", ")
    }
}
