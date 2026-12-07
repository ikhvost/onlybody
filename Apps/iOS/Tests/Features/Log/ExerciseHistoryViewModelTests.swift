import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ExerciseHistoryViewModelTests {
    @Test func changingUnitsConvertsHistoryWithoutRewritingIt() async {
        let repository = MockSessionRepository()
        let item = SessionItemSnapshot(exerciseName: "Squats", setReps: [12], setWeightsKg: [20])
        repository.stubbedSessions = [SessionSnapshot(items: [item])]
        let preferences = WorkoutPreferences()
        let model = ExerciseHistoryViewModel(exerciseName: "Squats", sessions: repository, preferences: preferences)
        await model.load()
        #expect(model.weightText(kilograms: 20) == "20 kg")
        preferences.weightUnit = .pounds
        #expect(model.weightText(kilograms: 20) == WeightUnit.pounds.formatted(kilograms: 20))
        #expect(model.entries.first?.items == [item])
        preferences.weightUnit = .kilograms
        #expect(model.weightText(kilograms: 20) == "20 kg")
        #expect(repository.stubbedSessions.first?.items == [item])
        #expect(repository.savedSessions.isEmpty)
    }

    @Test func showsAllCompletedMatchingSessionsNewestFirst() async {
        let repo = MockSessionRepository()
        let completed = SessionItemSnapshot(order: 1, exerciseName: "Squats", setReps: [12, 8], weightKg: 2.5)
        let repeated = SessionItemSnapshot(order: 0, exerciseName: "Squats", setReps: [6], weightKg: 5)
        let skipped = SessionItemSnapshot(exerciseName: "Squats", setReps: [])
        let other = SessionItemSnapshot(exerciseName: "Jump Squats", setReps: [20])
        let older = SessionSnapshot(date: Date(timeIntervalSince1970: 10), workoutName: "Legs", items: [completed])
        let newer = SessionSnapshot(date: Date(timeIntervalSince1970: 20), workoutName: "Full Body", items: [completed, other, skipped, repeated])
        repo.stubbedSessions = [older, SessionSnapshot(items: [skipped, other]), newer]
        let vm = ExerciseHistoryViewModel(exerciseName: "Squats", sessions: repo)

        await vm.load()

        #expect(vm.entries.map(\.id) == [newer.id, older.id])
        #expect(vm.entries[0].items == [repeated, completed])
        #expect(vm.entries[0].date == newer.date)
        #expect(vm.entries[0].workoutName == "Full Body")
        #expect(vm.entries[0].items.map(\.weightKg) == [5, 2.5])
        #expect(vm.entries[0].totalReps == 26)
        #expect(vm.entries[0].totalSets == 3)
        #expect(repo.savedSessions.isEmpty)
        #expect(!vm.isLoading)
    }

    @Test func unknownExerciseAndSkippedSetsHaveEmptyHistory() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(exerciseName: "Squats")])]
        for name in ["Squats", "Unknown"] {
            let vm = ExerciseHistoryViewModel(exerciseName: name, sessions: repo)
            await vm.load()
            #expect(vm.entries.isEmpty)
            #expect(vm.errorMessage == nil)
        }
    }

    @Test func retainsZeroRepSetsAndUnknownHistoricalWeight() async {
        let repo = MockSessionRepository()
        repo.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(exerciseName: "Plank", setReps: [0])])]
        let vm = ExerciseHistoryViewModel(exerciseName: "Plank", sessions: repo)
        await vm.load()
        #expect(vm.entries.first?.totalSets == 1)
        #expect(vm.entries.first?.totalReps == 0)
        #expect(vm.entries.first?.items.first?.weightKg == nil)
    }

    @Test func retryAfterFailureLoadsHistoryAndRefreshDoesNotDuplicateEntries() async {
        let repo = MockSessionRepository()
        repo.shouldThrow = true
        let vm = ExerciseHistoryViewModel(exerciseName: "Squats", sessions: repo)
        await vm.load()
        #expect(vm.errorMessage != nil)
        #expect(!vm.isLoading)
        repo.shouldThrow = false
        repo.stubbedSessions = [SessionSnapshot(items: [SessionItemSnapshot(exerciseName: "Squats", setReps: [10])])]
        await vm.load()
        await vm.load()
        #expect(vm.errorMessage == nil)
        #expect(vm.entries.count == 1)
        #expect(vm.entries.first?.totalReps == 10)
        #expect(repo.savedSessions.isEmpty)
    }

    @Test func perSetWeightNeverInfersMissingHistoryFromExerciseWeight() {
        let legacy = SessionItemSnapshot(setReps: [12, 10], weightKg: 5)
        #expect(legacy.weightForSet(at: 0) == nil)
        let recorded = SessionItemSnapshot(setReps: [12, 10, 8], setWeightsKg: [0, 2.5, 5])
        #expect(recorded.weightForSet(at: 0) == 0)
        #expect(recorded.weightForSet(at: 1) == 2.5)
        #expect(recorded.weightForSet(at: 2) == 5)
        #expect(recorded.weightForSet(at: 3) == nil)
        #expect(recorded.weightForSet(at: -1) == nil)
    }

    @Test func progressSummaryAdaptsToWeightedBodyweightAndUnitChanges() async {
        let repo = MockSessionRepository()
        let first = SessionSnapshot(
            date: Date(timeIntervalSince1970: 1_000),
            workoutName: "Push A",
            items: [SessionItemSnapshot(exerciseName: "Bench Press", setReps: [8], setWeightsKg: [50])]
        )
        let second = SessionSnapshot(
            date: Date(timeIntervalSince1970: 2_000),
            workoutName: "Push B",
            items: [SessionItemSnapshot(exerciseName: "Bench Press", setReps: [10], setWeightsKg: [60])]
        )
        repo.stubbedSessions = [first, second]
        let preferences = WorkoutPreferences()
        let vm = ExerciseHistoryViewModel(exerciseName: "Bench Press", sessions: repo, preferences: preferences)
        await vm.load()

        #expect(vm.progress.hasWeightedHistory)
        #expect(vm.progress.hasTrendChart)
        #expect(vm.selectedMetric == .maxWeight)
        #expect(vm.formattedWeight(vm.progress.bestWeightKg) == "60 kg")
        #expect(vm.chartValue(for: vm.progress.points[1]) == 60)

        preferences.weightUnit = .pounds
        #expect(vm.formattedWeight(vm.progress.bestWeightKg) == WeightUnit.pounds.formatted(kilograms: 60))
        #expect(abs(vm.chartValue(for: vm.progress.points[1]) - WeightUnit.pounds.value(fromKilograms: 60)) < 0.001)

        let bwRepo = MockSessionRepository()
        bwRepo.stubbedSessions = [
            SessionSnapshot(
                date: Date(timeIntervalSince1970: 1_000),
                workoutName: "BW",
                items: [SessionItemSnapshot(exerciseName: "Push-Ups", setReps: [12, 10], setWeightsKg: [0, 0])]
            )
        ]
        let bwVM = ExerciseHistoryViewModel(exerciseName: "Push-Ups", sessions: bwRepo, preferences: preferences)
        await bwVM.load()
        #expect(!bwVM.progress.hasWeightedHistory)
        #expect(bwVM.selectedMetric == .maxSetReps)
        #expect(bwVM.progress.bestSetReps == 12)
        #expect(bwVM.progress.bestTotalReps == 22)

        let plankRepo = MockSessionRepository()
        plankRepo.stubbedSessions = [
            SessionSnapshot(
                date: Date(timeIntervalSince1970: 1_000),
                workoutName: "Core",
                items: [SessionItemSnapshot(exerciseName: "Plank", setReps: [30, 45])]
            )
        ]
        let plankVM = ExerciseHistoryViewModel(exerciseName: "Plank", sessions: plankRepo, preferences: preferences)
        await plankVM.load()
        #expect(plankVM.isTimed)
        #expect(plankVM.progress.isTimed)
        #expect(plankVM.formattedMetricValue(45, metric: .maxSetReps, locale: Locale(identifier: "en_US")) == "45 sec")
    }

}
