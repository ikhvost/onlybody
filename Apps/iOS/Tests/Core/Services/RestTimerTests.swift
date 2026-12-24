import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct RestTimerTests {
    @Test func finishesUsingElapsedTimeAfterBackgroundGap() async throws {
        let time = ManualWorkoutTimeSource()
        var finishes = 0
        let timer = RestTimer(time: time, onFinished: { finishes += 1 })
        timer.start(seconds: 90, nextExercise: "Pull-Ups")
        #expect(timer.isActive)
        #expect(timer.nextExerciseName == "Pull-Ups")
        await time.waitForSleepers(1)
        #expect(time.sleeperCount == 1)
        time.advance(seconds: 95)
        await time.waitForSleepers(0)
        try #require(await TestSync.waitUntil { !timer.isActive })
        #expect(timer.remainingSeconds == 0)
        #expect(!timer.isActive)
        #expect(finishes == 1)
        time.advance(seconds: 120)
        await TestSync.settle()
        #expect(finishes == 1)
    }

    @Test func restartingCancelsPreviousCountdown() async throws {
        let time = ManualWorkoutTimeSource()
        var finishes = 0
        let timer = RestTimer(time: time, onFinished: { finishes += 1 })
        timer.start(seconds: 60)
        await time.waitForSleepers(1)
        timer.start(seconds: 30)
        await TestSync.settle()
        #expect(time.sleeperCount == 1)
        time.advance(seconds: 5)
        try #require(await TestSync.waitUntil { timer.remainingSeconds != 30 })
        #expect(timer.remainingSeconds == 25)
        #expect(finishes == 0)
        timer.skip()
        await time.waitForSleepers(0)
        time.advance(seconds: 120)
        #expect(timer.remainingSeconds == 0)
        #expect(!timer.isActive)
        #expect(timer.nextExerciseName.isEmpty)
        #expect(finishes == 0)
    }

    @Test(arguments: [0, -1, -100])
    func nonpositiveDurationIsInactive(seconds: Int) {
        var finishes = 0
        let timer = RestTimer(time: ManualWorkoutTimeSource(), onFinished: { finishes += 1 })
        timer.start(seconds: seconds)
        #expect(!timer.isActive)
        #expect(timer.remainingSeconds == 0)
        #expect(finishes == 0)
    }

    @Test func onlyTheReplacementCountdownCanFinish() async throws {
        let time = ManualWorkoutTimeSource()
        var finishes = 0
        let timer = RestTimer(time: time, onFinished: { finishes += 1 })
        timer.start(seconds: 5)
        await time.waitForSleepers(1)
        timer.start(seconds: 20)
        await TestSync.settle()
        time.advance(seconds: 5)
        try #require(await TestSync.waitUntil { timer.remainingSeconds != 20 })
        #expect(finishes == 0)
        await time.waitForSleepers(1)
        time.advance(seconds: 15)
        try #require(await TestSync.waitUntil { !timer.isActive })
        #expect(!timer.isActive)
        #expect(finishes == 1)
    }
    @Test func extensionMovesDeadlineWithoutRestartingOrPlayingCue() async throws {
        let time = ManualWorkoutTimeSource()
        var cues = 0
        let timer = RestTimer(time: time, onFinished: { cues += 1 })
        timer.start(seconds: 30)
        await time.waitForSleepers(1)
        time.advance(seconds: 10)
        timer.add(seconds: 15)
        #expect(timer.remainingSeconds == 35)
        await time.waitForSleepers(1)
        time.advance(seconds: 20)
        await TestSync.settle()
        #expect(timer.isActive)
        #expect(cues == 0)
        await time.waitForSleepers(1)
        time.advance(seconds: 15)
        try #require(await TestSync.waitUntil { !timer.isActive })
        #expect(!timer.isActive)
        #expect(cues == 1)
        timer.add(seconds: 15)
        #expect(!timer.isActive)
    }

}
