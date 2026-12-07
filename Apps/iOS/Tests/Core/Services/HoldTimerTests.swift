import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct HoldTimerTests {
    @Test func preparesThreeSecondsThenTransitionsToHoldingAndFiresStartCueOnce() async {
        let time = ManualWorkoutTimeSource()
        var holdStarts = 0
        var targetHits = 0
        let setID = WorkoutSetID(itemID: UUID(), index: 0)
        let timer = HoldTimer(
            time: time,
            onHoldStarted: { holdStarts += 1 },
            onTargetReached: { targetHits += 1 }
        )

        timer.start(setID: setID, targetSeconds: 10)
        #expect(timer.isActive)
        #expect(timer.isPreparing)
        #expect(timer.preparationRemainingSeconds == 3)
        #expect(holdStarts == 0)
        await time.waitForSleepers(1)

        time.advance(seconds: 1)
        for _ in 0..<100 where timer.preparationRemainingSeconds == 3 { await Task.yield() }
        #expect(timer.isPreparing)
        #expect(timer.preparationRemainingSeconds == 2)
        #expect(holdStarts == 0)

        await time.waitForSleepers(1)
        time.advance(seconds: 2)
        for _ in 0..<100 where timer.isPreparing { await Task.yield() }
        #expect(timer.isHolding)
        #expect(timer.elapsedSeconds == 0)
        #expect(holdStarts == 1)
        #expect(targetHits == 0)

        await time.waitForSleepers(1)
        time.advance(seconds: 5)
        for _ in 0..<100 where timer.elapsedSeconds == 0 { await Task.yield() }
        #expect(timer.elapsedSeconds == 5)
        #expect(holdStarts == 1)
        #expect(targetHits == 0)

        timer.cancel()
        await time.waitForSleepers(0)
        #expect(!timer.isActive)
        #expect(timer.phase == .idle)
    }

    @Test func backgroundGapSynchronizesThroughPrepAndFiresTargetCueOncePastTarget() async {
        let time = ManualWorkoutTimeSource()
        var holdStarts = 0
        var targetHits = 0
        let setID = WorkoutSetID(itemID: UUID(), index: 1)
        let timer = HoldTimer(
            time: time,
            onHoldStarted: { holdStarts += 1 },
            onTargetReached: { targetHits += 1 }
        )

        timer.start(setID: setID, targetSeconds: 20)
        #expect(timer.isPreparing)
        time.advance(seconds: 28)
        timer.synchronize()

        #expect(timer.isHolding)
        #expect(timer.elapsedSeconds == 25)
        #expect(timer.hasReachedTarget)
        #expect(holdStarts == 1)
        #expect(targetHits == 1)

        time.advance(seconds: 10)
        timer.synchronize()
        #expect(timer.elapsedSeconds == 35)
        #expect(holdStarts == 1)
        #expect(targetHits == 1)
        timer.cancel()
    }

    @Test func stopDuringHoldingReturnsAtLeastOneSecondAndStopDuringPrepCancels() async {
        let time = ManualWorkoutTimeSource()
        let setID = WorkoutSetID(itemID: UUID(), index: 0)
        let timer = HoldTimer(time: time)

        timer.start(setID: setID, targetSeconds: 30)
        time.advance(seconds: 1)
        #expect(timer.stop() == nil)
        #expect(!timer.isActive)

        timer.start(setID: setID, targetSeconds: 30)
        time.advance(seconds: 3)
        let immediate = timer.stop()
        #expect(immediate?.setID == setID)
        #expect(immediate?.elapsedSeconds == 1)
        #expect(!timer.isActive)

        timer.start(setID: setID, targetSeconds: 30)
        time.advance(seconds: 48)
        let completed = timer.stop()
        #expect(completed?.setID == setID)
        #expect(completed?.elapsedSeconds == 45)
        #expect(!timer.isActive)
    }

    @Test func zeroTargetNeverFiresTargetCueAndCancelSuppressesCues() async {
        let time = ManualWorkoutTimeSource()
        var holdStarts = 0
        var targetHits = 0
        let setID = WorkoutSetID(itemID: UUID(), index: 0)
        let timer = HoldTimer(
            time: time,
            onHoldStarted: { holdStarts += 1 },
            onTargetReached: { targetHits += 1 }
        )

        timer.start(setID: setID, targetSeconds: 0)
        time.advance(seconds: 63)
        timer.synchronize()
        #expect(timer.isHolding)
        #expect(timer.elapsedSeconds == 60)
        #expect(!timer.hasReachedTarget)
        #expect(holdStarts == 1)
        #expect(targetHits == 0)

        timer.cancel()
        time.advance(seconds: 30)
        for _ in 0..<100 { await Task.yield() }
        #expect(holdStarts == 1)
        #expect(targetHits == 0)
    }
}
