import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct WorkoutCompletionSummaryCalculatorTests {
    private var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return cal
    }

    @Test func calculatesCompletedOnlyMusclesVolumeRecordsDeltasAndStreak() throws {
        let cal = calendar
        let today = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 10)))
        let yesterday = try #require(cal.date(byAdding: .day, value: -1, to: today))

        let bench = ExerciseSnapshot(name: "Bench", primaryMuscle: "Chest", secondaryMuscles: ["Triceps"])
        let squats = ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads", secondaryMuscles: ["Glutes"])
        let benchItem = WorkoutItemSnapshot(order: 0, sets: 3, targetReps: 10, exercise: bench)
        let squatItem = WorkoutItemSnapshot(order: 1, sets: 2, targetReps: 10, exercise: squats)

        let priorSession = SessionSnapshot(
            date: yesterday,
            durationSeconds: 1200,
            workoutName: "Upper",
            items: [
                SessionItemSnapshot(
                    order: 0,
                    exerciseName: "Bench",
                    plannedSets: 3,
                    plannedReps: 10,
                    setReps: [8, 8],
                    weightKg: 50,
                    setWeightsKg: [50, 50]
                )
            ]
        )

        let rows: [WorkoutSetID: WorkoutSetDraft] = [
            WorkoutSetID(itemID: benchItem.id, index: 0): WorkoutSetDraft(reps: 10, weightKg: 60, isDone: true),
            WorkoutSetID(itemID: benchItem.id, index: 1): WorkoutSetDraft(reps: 8, weightKg: 60, isDone: true),
            WorkoutSetID(itemID: benchItem.id, index: 2): WorkoutSetDraft(reps: 10, weightKg: 60, isDone: false),
            WorkoutSetID(itemID: squatItem.id, index: 0): WorkoutSetDraft(reps: 12, weightKg: 0, isDone: false)
        ]

        let summary = WorkoutCompletionSummaryCalculator().calculate(WorkoutCompletionSummaryInput(
            sessionID: UUID(),
            workoutName: "Upper",
            finishedAt: today,
            durationSeconds: 1000,
            items: [benchItem, squatItem],
            completedRows: rows,
            priorSessions: [priorSession],
            weeklyStreakGoal: 2,
            calendar: cal
        ))

        #expect(summary.completedSets == 2)
        #expect(summary.plannedSets == 5)
        #expect(summary.totalReps == 18)
        #expect(summary.totalVolumeKg == 1080)
        #expect(summary.hasWeightedSets)
        #expect(summary.durationDeltaSeconds == -200)
        #expect(summary.muscleSummary.higherVolume == ["Chest"])
        #expect(!summary.muscleSummary.diagram.primary.contains(.quads))
        #expect(summary.exercises.count == 1)
        #expect(summary.exercises[0].delta?.repsDelta == 2)
        #expect(summary.exercises[0].delta?.maxWeightKgDelta == 10)
        #expect(summary.records.contains { $0.kind == .maxWeight && $0.value == 60 })
        #expect(summary.records.contains { $0.kind == .maxSetReps && $0.value == 10 })
        #expect(summary.streakStats.current == 1)
        #expect(summary.streakStats.longest == 1)
        #expect(summary.streakStats.currentWeekCompleted == 2)
        #expect(summary.streakStats.weeklyGoal == 2)
    }

    @Test func skipsFakeRecordsOnFirstSessionAndStaysIdempotentWhenSavedSessionIncluded() throws {
        let cal = calendar
        let today = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 10)))
        let sessionID = UUID()
        let pushups = ExerciseSnapshot(name: "Push-Ups", primaryMuscle: "Chest")
        let item = WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 12, exercise: pushups)
        let rows: [WorkoutSetID: WorkoutSetDraft] = [
            WorkoutSetID(itemID: item.id, index: 0): WorkoutSetDraft(reps: 15, weightKg: 0, isDone: true)
        ]
        let savedSelf = SessionSnapshot(
            id: sessionID,
            date: today,
            durationSeconds: 300,
            workoutName: "Push",
            items: [SessionItemSnapshot(order: 0, exerciseName: "Push-Ups", plannedSets: 2, plannedReps: 12, setReps: [15])]
        )

        let summary = WorkoutCompletionSummaryCalculator().calculate(WorkoutCompletionSummaryInput(
            sessionID: sessionID,
            workoutName: "Push",
            finishedAt: today,
            durationSeconds: 300,
            items: [item],
            completedRows: rows,
            priorSessions: [savedSelf],
            calendar: cal
        ))

        #expect(summary.records.isEmpty)
        #expect(!summary.hasWeightedSets)
        #expect(summary.streakStats.total == 1)
        #expect(summary.streakStats.current == 0)
        #expect(summary.streakStats.currentWeekCompleted == 1)
        #expect(summary.streakStats.weeklyGoal == 3)
    }

    @Test func separatesHoldSecondsFromRepsAndSkipsVolumeTonnageForTimedExercises() throws {
        let cal = calendar
        let today = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 10)))
        let yesterday = try #require(cal.date(byAdding: .day, value: -1, to: today))

        let plank = ExerciseSnapshot(name: "Plank", primaryMuscle: "Core")
        let carry = ExerciseSnapshot(name: "Dumbbell Farmer Carry", primaryMuscle: "Forearms")
        let plankItem = WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 30, exercise: plank)
        let carryItem = WorkoutItemSnapshot(order: 1, sets: 1, targetReps: 30, exercise: carry)

        let prior = SessionSnapshot(
            date: yesterday,
            durationSeconds: 600,
            workoutName: "Core",
            items: [
                SessionItemSnapshot(order: 0, exerciseName: "Plank", plannedSets: 2, plannedReps: 30, setReps: [30, 30]),
                SessionItemSnapshot(
                    order: 1,
                    exerciseName: "Dumbbell Farmer Carry",
                    plannedSets: 1,
                    plannedReps: 30,
                    setReps: [30],
                    weightKg: 20,
                    setWeightsKg: [20]
                ),
            ]
        )

        let rows: [WorkoutSetID: WorkoutSetDraft] = [
            WorkoutSetID(itemID: plankItem.id, index: 0): WorkoutSetDraft(reps: 45, weightKg: 0, isDone: true),
            WorkoutSetID(itemID: plankItem.id, index: 1): WorkoutSetDraft(reps: 40, weightKg: 0, isDone: true),
            WorkoutSetID(itemID: carryItem.id, index: 0): WorkoutSetDraft(reps: 40, weightKg: 24, isDone: true),
        ]

        let summary = WorkoutCompletionSummaryCalculator().calculate(WorkoutCompletionSummaryInput(
            sessionID: UUID(),
            workoutName: "Core",
            finishedAt: today,
            durationSeconds: 700,
            items: [plankItem, carryItem],
            completedRows: rows,
            priorSessions: [prior],
            calendar: cal
        ))

        #expect(summary.totalReps == 0)
        #expect(summary.totalHoldSeconds == 125)
        #expect(summary.totalVolumeKg == 0)
        #expect(summary.records.contains { $0.exerciseName == "Plank" && $0.kind == .maxSetReps && $0.value == 45 })
        #expect(summary.records.contains { $0.exerciseName == "Dumbbell Farmer Carry" && $0.kind == .maxWeight && $0.value == 24 })
    }
}
