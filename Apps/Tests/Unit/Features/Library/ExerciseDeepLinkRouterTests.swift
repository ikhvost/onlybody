import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ExerciseDeepLinkRouterTests {
    private let squats = ExerciseSnapshot(name: "Bulgarian Split Squats", primaryMuscle: "Quads")
    private let pushUps = ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest")

    @Test func validURLRoutesToLibraryWhenRecoveredWithoutActiveWorkout() async throws {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = [squats, pushUps]
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)
        await router.setActiveWorkoutState(restored: true, isPresented: false)

        let url = try #require(URL(string: "https://onlybody.app/ob/e/bulgarian-split-squats"))
        await router.receive(url)

        #expect(router.libraryExercise == squats)
        #expect(router.activeWorkoutExercise == nil)
        #expect(router.needsLibraryFallback == false)
        #expect(router.consumeLibraryExercise() == squats)
        #expect(router.libraryExercise == nil)
    }

    @Test func wrongBrandAndInvalidURLsAreIgnored() async throws {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = [squats]
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)
        await router.setActiveWorkoutState(restored: true, isPresented: false)

        let wrongBrand = try #require(URL(string: "https://onlybody.app/ow/e/bulgarian-split-squats"))
        let invalid = try #require(URL(string: "https://onlybody.app/ob/e/bad_slug"))
        await router.receive(wrongBrand)
        await router.receive(invalid)

        #expect(router.libraryExercise == nil)
        #expect(router.activeWorkoutExercise == nil)
        #expect(router.needsLibraryFallback == false)
    }

    @Test func unknownSlugTriggersLibraryFallbackOnlyOutsideActiveWorkout() async throws {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = [squats]
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)
        let unknown = try #require(URL(string: "https://onlybody.app/ob/e/future-exercise"))

        await router.setActiveWorkoutState(restored: true, isPresented: true)
        await router.receive(unknown)
        #expect(router.activeWorkoutExercise == nil)
        #expect(router.needsLibraryFallback == false)

        await router.setActiveWorkoutState(restored: true, isPresented: false)
        await router.receive(unknown)
        #expect(router.needsLibraryFallback == true)
        #expect(router.consumeLibraryFallback() == true)
        #expect(router.needsLibraryFallback == false)
    }

    @Test func coldLaunchBuffersURLUntilWorkoutRecoveryCompletesWithoutWorkout() async throws {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = [squats]
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)

        let url = try #require(URL(string: "https://onlybody.app/ob/e/bulgarian-split-squats"))
        await router.receive(url)
        #expect(router.libraryExercise == nil)
        #expect(router.activeWorkoutExercise == nil)

        await router.setActiveWorkoutState(restored: true, isPresented: false)
        #expect(router.libraryExercise == squats)
        #expect(router.activeWorkoutExercise == nil)
    }

    @Test func coldLaunchBuffersURLAndOpensSheetWhenActiveWorkoutRestores() async throws {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = [squats]
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)

        let url = try #require(URL(string: "https://onlybody.app/ob/e/bulgarian-split-squats"))
        await router.receive(url)
        #expect(router.activeWorkoutExercise == nil)

        await router.setActiveWorkoutState(restored: true, isPresented: true)
        #expect(router.activeWorkoutExercise == squats)
        #expect(router.libraryExercise == nil)
    }

    @Test func warmLaunchDuringActiveWorkoutReplacesOpenSheetCleanly() async throws {
        let repository = MockExerciseRepository()
        repository.stubbedAllExercises = [squats, pushUps]
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)
        await router.setActiveWorkoutState(restored: true, isPresented: true)

        let first = try #require(URL(string: "https://onlybody.app/ob/e/bulgarian-split-squats"))
        let second = try #require(URL(string: "https://onlybody.app/ob/e/standard-push-ups"))
        await router.receive(first)
        #expect(router.activeWorkoutExercise == squats)

        await router.receive(second)
        #expect(router.activeWorkoutExercise == pushUps)
        #expect(router.libraryExercise == nil)

        router.dismissActiveWorkoutExercise()
        #expect(router.activeWorkoutExercise == nil)
    }

    @Test func repositoryErrorIsHandledGracefully() async throws {
        let repository = MockExerciseRepository()
        repository.shouldThrow = true
        let router = ExerciseDeepLinkRouter(exercises: repository, brand: .onlyBody)
        await router.setActiveWorkoutState(restored: true, isPresented: false)

        let url = try #require(URL(string: "https://onlybody.app/ob/e/bulgarian-split-squats"))
        await router.receive(url)

        #expect(router.libraryExercise == nil)
        #expect(router.activeWorkoutExercise == nil)
        #expect(router.needsLibraryFallback == false)
    }
}
