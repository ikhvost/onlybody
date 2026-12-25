import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct WatchWireSyncTests {
    @Test func wireCodecRoundTripsEnvelopeAndCommandViaDataAndDictionary() throws {
        let codec = WatchWireCodec()
        let sessionID = UUID()
        let setID = WorkoutSetID(itemID: UUID(), index: 1)
        let now = Date(timeIntervalSince1970: 1_760_000_000.123)
        let state = WatchWorkoutState(
            revision: 7,
            sessionID: sessionID,
            workoutName: "Upper",
            startedAt: now,
            activityType: .traditionalStrengthTraining,
            exerciseName: "Bench Press",
            setID: setID,
            setNumber: 2,
            totalSets: 4,
            isCurrentSetDone: false,
            reps: 8,
            weightKg: 80,
            showsWeight: true,
            weightUnit: .kilograms,
            isTimed: false,
            restStartedAt: now,
            restDeadline: now.addingTimeInterval(60),
            languageIdentifier: "uk"
        )

        let envelopeData = try codec.encode(.envelope(.active(state)))
        let decodedEnvelope = try codec.decode(envelopeData)
        #expect(decodedEnvelope == .envelope(.active(state)))

        let command = WatchWorkoutCommand(
            sessionID: sessionID,
            kind: .updateWeightKg(setID: setID, weightKg: 82.5),
            sentAt: now
        )
        let dictionary = try codec.encodeDictionary(.command(command))
        let decodedCommand = try codec.decodeDictionary(dictionary)
        #expect(decodedCommand == .command(command))
    }

    @Test func deduplicatorRejectsDuplicatesAndEvictsOldestBeyondCapacity() {
        var deduplicator = WatchCommandDeduplicator(capacity: 2)
        let first = UUID()
        let second = UUID()
        let third = UUID()

        let firstNew = deduplicator.markIfNew(first)
        let firstDup = deduplicator.markIfNew(first)
        let secondNew = deduplicator.markIfNew(second)
        let thirdNew = deduplicator.markIfNew(third)
        let secondStillSeen = deduplicator.markIfNew(second)
        let firstAfterEvict = deduplicator.markIfNew(first)
        #expect(firstNew)
        #expect(!firstDup)
        #expect(secondNew)
        #expect(thirdNew)
        #expect(!secondStillSeen)
        #expect(firstAfterEvict)
    }

    @Test func reconcilerEnforcesRevisionsResetsOnNewSessionAndStepsUnits() {
        var reconciler = WatchStateReconciler()
        let sessionA = UUID()
        let sessionB = UUID()
        let setA = WorkoutSetID(itemID: UUID(), index: 0)
        let setB = WorkoutSetID(itemID: UUID(), index: 0)
        let now = Date(timeIntervalSince1970: 1_760_000_000)

        let stateA2 = WatchWorkoutState(
            revision: 2,
            sessionID: sessionA,
            workoutName: "Push",
            startedAt: now,
            activityType: .functionalStrengthTraining,
            exerciseName: "Push-Ups",
            setID: setA,
            setNumber: 1,
            totalSets: 3,
            isCurrentSetDone: false,
            reps: 10,
            weightKg: 20,
            showsWeight: true,
            weightUnit: .kilograms,
            isTimed: false,
            restDeadline: now.addingTimeInterval(30)
        )
        let stateA1 = WatchWorkoutState(
            revision: 1,
            sessionID: sessionA,
            workoutName: "Push",
            startedAt: now,
            activityType: .functionalStrengthTraining,
            exerciseName: "Stale",
            setID: setA,
            setNumber: 1,
            totalSets: 3,
            isCurrentSetDone: false,
            reps: 1,
            weightKg: 0,
            showsWeight: false,
            weightUnit: .kilograms,
            isTimed: false
        )

        let appliedA2 = reconciler.apply(.active(stateA2))
        let appliedA1 = reconciler.apply(.active(stateA1))
        #expect(appliedA2)
        #expect(!appliedA1)
        #expect(reconciler.state?.exerciseName == "Push-Ups")

        let steppedReps = reconciler.stepReps(increasing: true)
        #expect(steppedReps?.reps == 11)
        let steppedWeight = reconciler.stepWeight(increasing: true)
        #expect(steppedWeight?.weightKg == 22.5)
        let extended = reconciler.extendRest(seconds: 15, now: now)
        #expect(extended)
        #expect(reconciler.state?.restDeadline == now.addingTimeInterval(45))
        let skipped = reconciler.skipRest()
        #expect(skipped)
        #expect(reconciler.state?.restDeadline == nil)

        var stateBLb = stateA1
        stateBLb.sessionID = sessionB
        stateBLb.revision = 1
        stateBLb.setID = setB
        stateBLb.showsWeight = true
        stateBLb.weightUnit = .pounds
        stateBLb.weightKg = WeightUnit.pounds.kilograms(from: 100)

        let appliedB = reconciler.apply(.active(stateBLb))
        #expect(appliedB)
        #expect(reconciler.state?.sessionID == sessionB)
        let lbStep = reconciler.stepWeight(increasing: true)
        #expect(abs((lbStep?.weightKg ?? 0) - WeightUnit.pounds.kilograms(from: 105)) < 0.001)

        let endedStale = reconciler.apply(.ended(sessionID: sessionA, discarded: false))
        #expect(!endedStale)
        #expect(reconciler.state != nil)
        let endedCurrent = reconciler.apply(.ended(sessionID: sessionB, discarded: false))
        #expect(endedCurrent)
        #expect(reconciler.state == nil)
    }
}
