import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ActiveWorkoutSessionStateTests {
    @Test func numberEditingClearsOnFocusAndRestoresEmptyOnBlur() {
        let exercise = ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads")
        let item = WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 12, restSeconds: 60, exercise: exercise)
        var state = ActiveWorkoutSessionState()
        state.populate(from: WorkoutSnapshot(name: "Legs", items: [item]))
        let setID = WorkoutSetID(itemID: item.id, index: 0)
        let field = WorkoutSetField.reps(setID)

        state.beginNumberEditing(field)
        #expect(state.row(setID).repsInput == "")
        #expect(state.row(setID).reps == 12)

        state.endNumberEditing(field)
        #expect(state.row(setID).repsInput == nil)
        #expect(state.row(setID).reps == 12)
        #expect(!state.hasInvalidNumbers)
    }

    @Test func removeSetFreezesHistoryDefaultsAndPreservesSurvivingOrdinals() {
        let exercise = ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads")
        let item = WorkoutItemSnapshot(order: 0, sets: 3, targetReps: 10, restSeconds: 60, exercise: exercise)
        var state = ActiveWorkoutSessionState()
        state.populate(from: WorkoutSnapshot(name: "Legs", items: [item]))
        state.previousPerformances = [
            "Squats": [SessionItemSnapshot(exerciseName: "Squats", plannedSets: 3, plannedReps: 10, setReps: [8, 9, 10])]
        ]
        state.beginSession()

        let ordinalBefore = state.setPresentation(WorkoutSetID(itemID: item.id, index: 2)).ordinal
        let removed = state.removeSet(WorkoutSetID(itemID: item.id, index: 0), hasStarted: true, canEdit: true)
        #expect(removed)
        #expect(state.items[0].sets == 2)
        #expect(state.row(WorkoutSetID(itemID: item.id, index: 0)).reps == 9)
        #expect(state.row(WorkoutSetID(itemID: item.id, index: 1)).reps == 10)
        #expect(state.setPresentation(WorkoutSetID(itemID: item.id, index: 1)).ordinal == ordinalBefore)
    }

    @Test func toggleSetAdvancesToNextIncompleteExerciseAndFinishes() {
        let exA = ExerciseSnapshot(name: "Push-Ups", primaryMuscle: "Chest")
        let exB = ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads")
        let itemA = WorkoutItemSnapshot(order: 0, sets: 1, targetReps: 10, restSeconds: 45, exercise: exA)
        let itemB = WorkoutItemSnapshot(order: 1, sets: 1, targetReps: 12, restSeconds: 60, exercise: exB)
        var state = ActiveWorkoutSessionState()
        state.populate(from: WorkoutSnapshot(name: "Full Body", items: [itemA, itemB]))
        state.beginSession()

        let first = state.toggleSet(WorkoutSetID(itemID: itemA.id, index: 0))
        if case .completedStartRest(let seconds) = first {
            #expect(seconds == 45)
        } else {
            Issue.record("Expected rest after completing first set")
        }
        #expect(state.currentItemID == itemB.id)
        #expect(state.viewedItemID == itemB.id)

        let last = state.toggleSet(WorkoutSetID(itemID: itemB.id, index: 0))
        if case .completedAll = last {
            #expect(state.allSetsCompleted)
            #expect(state.showsExerciseList)
        } else {
            Issue.record("Expected completedAll after final set")
        }
    }

    @Test func exerciseAddMoveReplaceAndRemoveMaintainContiguousOrder() {
        let exA = ExerciseSnapshot(name: "Push-Ups", primaryMuscle: "Chest")
        let exB = ExerciseSnapshot(name: "Squats", primaryMuscle: "Quads")
        let exC = ExerciseSnapshot(name: "Plank", primaryMuscle: "Core")
        let itemA = WorkoutItemSnapshot(order: 0, sets: 2, targetReps: 10, restSeconds: 45, exercise: exA)
        var state = ActiveWorkoutSessionState()
        state.populate(from: WorkoutSnapshot(name: "Mixed", items: [itemA]))
        state.beginSession()

        let added = state.addExercise(exB, hasStarted: true)
        #expect(added != nil)
        guard let added else { return }
        let moved = state.moveExercise(added.id, to: itemA.id)
        #expect(moved)
        #expect(state.items.map(\.order) == [0, 1])
        #expect(state.items[0].id == added.id)

        let replaced = state.replaceExercise(added.id, with: exC, canEdit: true)
        #expect(replaced)
        #expect(state.items[0].targetReps == exC.measurement.defaultTarget)

        let removed = state.removeExercise(added.id, hasStarted: true, canEdit: true)
        #expect(removed)
        #expect(state.items.count == 1)
        #expect(state.items[0].order == 0)
        #expect(state.items[0].id == itemA.id)
    }
}
