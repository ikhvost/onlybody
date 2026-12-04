import Foundation
import Observation

/// Independent picker state; changing it never alters library filters.
@MainActor @Observable
final class ExercisePickerViewModel {
    private let locale: @MainActor () -> Locale
    var exercises: [ExerciseSnapshot]
    var searchText = ""
    var selectedFilter = "All"
    var selectedEquipment: String?
    var hasActiveFilters: Bool { !searchText.isEmpty || selectedFilter != "All" || selectedEquipment != nil }
    var equipmentOptions: [String] {
        ExerciseCatalog.equipmentOptions(for: exercises, locale: locale())
    }
    var filteredExercises: [ExerciseSnapshot] {
        let locale = locale()
        let matching = exercises.filter {
            $0.matchesSearch(searchText, locale: locale) && $0.matchesMuscleFilter(selectedFilter)
                && $0.matchesEquipmentFilter(selectedEquipment)
        }
        return ExerciseCatalog.sortedExercises(matching, locale: locale)
    }
    init(exercises: [ExerciseSnapshot], locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent }) {
        self.exercises = exercises
        self.locale = locale
    }

    func clearFilters() { searchText = ""; selectedFilter = "All"; selectedEquipment = nil }
}
