import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct SmartDurationPolicyTests {
    @Test func supportedDurationsAndLegacyLimits() {
        let policy = SmartDurationPolicy()
        #expect(policy.availableMinutes == [30, 45, 60, 90])
        for (minutes, count, maximum) in [(15, 3, 20), (30, 5, 35), (45, 6, 50), (60, 7, 65), (90, 9, 95)] {
            #expect(policy.maximumExercises(minutes: minutes) == count)
            #expect(policy.maximumSeconds(minutes: minutes) == maximum * 60)
            #expect(policy.targetSeconds(minutes: minutes) == minutes * 60)
            #expect(policy.minimumCompleteSeconds(minutes: minutes) == minutes * 54)
        }
    }

    @Test func invalidDurationsDoNotGainAnAllowance() {
        let policy = SmartDurationPolicy()
        for minutes in [-10, 0] {
            #expect(policy.targetSeconds(minutes: minutes) == 0)
            #expect(policy.maximumSeconds(minutes: minutes) == 0)
            #expect(policy.maximumExercises(minutes: minutes) == 0)
        }
        #expect(policy.maximumSeconds(minutes: .max) == 125 * 60)
    }
}
