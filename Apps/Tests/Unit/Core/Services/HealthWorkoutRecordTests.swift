import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct HealthWorkoutRecordTests {
    @Test func makeUsesStartedAtWhenValidAndFallsBackToPositiveDurationOtherwise() {
        let endDate = Date(timeIntervalSince1970: 1_764_889_000)
        let session = SessionSnapshot(
            id: UUID(),
            date: endDate,
            durationSeconds: 1800,
            workoutName: "Upper"
        )

        let withValidStart = HealthWorkoutRecord.make(
            session: session,
            startedAt: endDate.addingTimeInterval(-1500),
            activityType: .functionalStrengthTraining
        )
        #expect(withValidStart.startDate == endDate.addingTimeInterval(-1500))
        #expect(withValidStart.endDate == endDate)
        #expect(withValidStart.activityType == .functionalStrengthTraining)

        let withMissingStart = HealthWorkoutRecord.make(
            session: session,
            startedAt: nil,
            activityType: .traditionalStrengthTraining
        )
        #expect(withMissingStart.startDate == endDate.addingTimeInterval(-1800))
        #expect(withMissingStart.endDate == endDate)
        #expect(withMissingStart.activityType == .traditionalStrengthTraining)

        let zeroDurationSession = SessionSnapshot(
            id: UUID(),
            date: endDate,
            durationSeconds: 0,
            workoutName: "Quick"
        )
        let zeroFallback = HealthWorkoutRecord.make(
            session: zeroDurationSession,
            startedAt: endDate,
            activityType: .functionalStrengthTraining
        )
        #expect(zeroFallback.endDate > zeroFallback.startDate)
        #expect(zeroFallback.endDate.timeIntervalSince(zeroFallback.startDate) == 1)
    }
}
