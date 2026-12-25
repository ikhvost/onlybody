import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct ExerciseProgressCalculatorTests {
    @Test func emptyHistoryProducesEmptySummary() {
        let summary = ExerciseProgressCalculator().calculate(entries: [])
        #expect(summary == .empty)
        #expect(!summary.hasTrendChart)
        #expect(summary.availableMetrics == [.maxSetReps, .totalReps])
    }

    @Test func singleSessionCalculatesRecordsWithoutChart() {
        let item = SessionItemSnapshot(exerciseName: "Bench Press", setReps: [1, 5], setWeightsKg: [100, 80])
        let entry = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 1_000),
            workoutName: "Push",
            items: [item]
        )

        let summary = ExerciseProgressCalculator().calculate(entries: [entry])
        #expect(summary.hasWeightedHistory)
        #expect(!summary.hasTrendChart)
        #expect(summary.bestWeightKg == 100)
        #expect(abs(summary.bestEstimatedOneRepMaxKg - 100) < 0.001)
        #expect(summary.bestSetReps == 5)
        #expect(summary.bestTotalReps == 6)
        #expect(summary.defaultMetric == .maxWeight)
    }

    @Test func multiSessionSortsChronologicallyAndCalculatesEpleyOneRepMax() {
        let olderItem = SessionItemSnapshot(exerciseName: "Squats", setReps: [10], setWeightsKg: [60])
        let newerPart1 = SessionItemSnapshot(order: 0, exerciseName: "Squats", setReps: [5], setWeightsKg: [90])
        let newerPart2 = SessionItemSnapshot(order: 1, exerciseName: "Squats", setReps: [10], setWeightsKg: [60])
        let older = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 1_000),
            workoutName: "Legs A",
            items: [olderItem]
        )
        let newer = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 2_000),
            workoutName: "Legs B",
            items: [newerPart1, newerPart2]
        )

        let summary = ExerciseProgressCalculator().calculate(entries: [newer, older])
        #expect(summary.hasTrendChart)
        #expect(summary.points.map(\.id) == [older.id, newer.id])
        #expect(summary.points[0].maxWeightKg == 60)
        #expect(abs(summary.points[0].estimatedOneRepMaxKg - 80) < 0.001)
        #expect(summary.points[1].maxWeightKg == 90)
        #expect(abs(summary.points[1].estimatedOneRepMaxKg - 105) < 0.001)
        #expect(summary.points[1].totalReps == 15)
        #expect(summary.bestWeightKg == 90)
        #expect(abs(summary.bestEstimatedOneRepMaxKg - 105) < 0.001)
    }

    @Test func bodyweightHistoryUsesRepMetricsAndLegacyWeightFallsBack() {
        let bw1 = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 100),
            workoutName: "BW 1",
            items: [SessionItemSnapshot(exerciseName: "Pull-Ups", setReps: [8, 8], setWeightsKg: [0, 0])]
        )
        let bw2 = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 200),
            workoutName: "BW 2",
            items: [SessionItemSnapshot(exerciseName: "Pull-Ups", setReps: [10, 9], setWeightsKg: [0, 0])]
        )
        let bwSummary = ExerciseProgressCalculator().calculate(entries: [bw1, bw2])
        #expect(!bwSummary.hasWeightedHistory)
        #expect(bwSummary.hasTrendChart)
        #expect(bwSummary.defaultMetric == .maxSetReps)
        #expect(bwSummary.availableMetrics == [.maxSetReps, .totalReps])
        #expect(bwSummary.bestSetReps == 10)
        #expect(bwSummary.bestTotalReps == 19)

        let legacy = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 300),
            workoutName: "Legacy",
            items: [SessionItemSnapshot(exerciseName: "Pull-Ups", setReps: [6], weightKg: 10, setWeightsKg: nil)]
        )
        let legacySummary = ExerciseProgressCalculator().calculate(entries: [legacy])
        #expect(legacySummary.hasWeightedHistory)
        #expect(legacySummary.bestWeightKg == 10)
        #expect(abs(legacySummary.bestEstimatedOneRepMaxKg - 12) < 0.001)
    }

    @Test func timedExercisesExcludeOneRepMaxMetricEvenWhenWeighted() {
        let entry = ExerciseHistoryEntry(
            id: UUID(),
            date: Date(timeIntervalSince1970: 1_000),
            workoutName: "Carry",
            items: [SessionItemSnapshot(exerciseName: "Dumbbell Farmer Carry", setReps: [40], setWeightsKg: [24])]
        )
        let weightedTimed = ExerciseProgressCalculator().calculate(entries: [entry], isTimed: true)
        #expect(weightedTimed.isTimed)
        #expect(weightedTimed.hasWeightedHistory)
        #expect(weightedTimed.availableMetrics == [.maxWeight, .maxSetReps, .totalReps])
        #expect(!weightedTimed.availableMetrics.contains(.estimatedOneRepMax))
        #expect(weightedTimed.bestEstimatedOneRepMaxKg == 0)
        #expect(weightedTimed.bestSetReps == 40)
    }
}
