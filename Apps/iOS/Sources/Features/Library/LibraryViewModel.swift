import Foundation
import Observation

@MainActor
@Observable
final class LibraryViewModel {
    private let locale: @MainActor () -> Locale
    private let exercisesRepository: any ExerciseRepository

    var allExercises: [ExerciseSnapshot] = []
    var searchText = ""
    var selectedFilter = "All"
    var selectedEquipment: String?
    var equipmentOptions: [String] {
        ExerciseCatalog.equipmentOptions(for: allExercises, locale: locale())
    }
    var isLoading = false
    private var loadFailed = false
    var errorMessage: String? { loadFailed ? locale().string(.uiCouldNotLoadExerciseLibrary) : nil }

    let filters = ExerciseCatalog.filters

    var filteredExercises: [ExerciseSnapshot] {
        let locale = locale()
        return allExercises.filter {
            $0.matchesMuscleFilter(selectedFilter) &&
            $0.matchesEquipmentFilter(selectedEquipment) &&
            $0.matchesSearch(searchText, locale: locale)
        }
    }

    var displayedExercises: [ExerciseSnapshot] {
        ExerciseCatalog.sortedExercises(filteredExercises, locale: locale())
    }

    func clearFilters() { selectedFilter = "All"; selectedEquipment = nil; searchText = "" }

    init(exercises: any ExerciseRepository, locale: @escaping @MainActor () -> Locale = { .autoupdatingCurrent }) {
        self.locale = locale
        self.exercisesRepository = exercises
    }

    func exercise(id: UUID) -> ExerciseSnapshot? {
        allExercises.first { $0.id == id }
    }

    func includeIfNeeded(_ exercise: ExerciseSnapshot) {
        guard !allExercises.contains(where: { $0.id == exercise.id }) else { return }
        allExercises.append(exercise)
    }

    func load() async {
        guard !isLoading else {
            return
        }

        isLoading = true
        loadFailed = false
        defer { isLoading = false }

        do {
            allExercises = try await exercisesRepository.allExercises()
        } catch {
            loadFailed = true
        }
    }
}
