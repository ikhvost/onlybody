import Foundation
import Observation

/// Coordinates incoming exercise Universal Links across cold launch, library, and active workouts.
@MainActor
@Observable
final class ExerciseDeepLinkRouter {
    private let exercisesRepository: any ExerciseRepository
    private let brand: ProductBrand

    private(set) var libraryExercise: ExerciseSnapshot?
    private(set) var activeWorkoutExercise: ExerciseSnapshot?
    private(set) var needsLibraryFallback = false

    private var pendingSlug: String?
    private var isWorkoutRecoveryComplete = false
    private var isActiveWorkoutPresented = false
    private var isResolving = false

    /// Creates a router backed by the exercise repository for a single product brand.
    init(exercises: any ExerciseRepository, brand: ProductBrand) {
        self.exercisesRepository = exercises
        self.brand = brand
    }

    /// Records a valid incoming exercise Universal Link and resolves it when startup recovery completes.
    func receive(_ url: URL) async {
        guard let slug = ExerciseShareLink.exerciseSlug(from: url, brand: brand) else { return }
        pendingSlug = slug
        await resolvePendingIfReady()
    }

    /// Updates workout recovery and presentation state so queued deep links target the visible screen.
    func setActiveWorkoutState(restored: Bool, isPresented: Bool) async {
        isWorkoutRecoveryComplete = restored
        isActiveWorkoutPresented = isPresented
        await resolvePendingIfReady()
    }

    /// Returns and clears the pending Library destination exercise.
    func consumeLibraryExercise() -> ExerciseSnapshot? {
        defer { libraryExercise = nil }
        return libraryExercise
    }

    /// Returns and clears the flag requesting fallback navigation to the Library root.
    func consumeLibraryFallback() -> Bool {
        defer { needsLibraryFallback = false }
        return needsLibraryFallback
    }

    /// Clears the active-workout deep-link sheet state.
    func dismissActiveWorkoutExercise() {
        activeWorkoutExercise = nil
    }

    private func resolvePendingIfReady() async {
        guard !isResolving else { return }
        isResolving = true
        defer { isResolving = false }

        while isWorkoutRecoveryComplete, let slug = pendingSlug {
            pendingSlug = nil
            guard let all = try? await exercisesRepository.allExercises() else { return }
            if pendingSlug != nil { continue }

            if let match = ExerciseShareLink.match(slug: slug, in: all) {
                if isActiveWorkoutPresented {
                    activeWorkoutExercise = match
                } else {
                    libraryExercise = match
                }
            } else if !isActiveWorkoutPresented {
                needsLibraryFallback = true
            }
        }
    }
}
