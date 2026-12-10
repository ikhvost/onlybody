import Foundation

/// Detached workout payload written to Apple Health when a session completes.
nonisolated struct HealthWorkoutRecord: Sendable, Equatable {
    let sessionID: UUID
    let workoutName: String
    let startDate: Date
    let endDate: Date
    let activityType: HealthWorkoutActivityType

    static func make(
        session: SessionSnapshot,
        startedAt: Date?,
        activityType: HealthWorkoutActivityType
    ) -> HealthWorkoutRecord {
        let endDate = session.date
        let startDate: Date
        if let startedAt, endDate > startedAt {
            startDate = startedAt
        } else {
            let fallbackDuration = TimeInterval(max(1, session.durationSeconds))
            startDate = endDate.addingTimeInterval(-fallbackDuration)
        }
        return HealthWorkoutRecord(
            sessionID: session.id,
            workoutName: session.workoutName,
            startDate: startDate,
            endDate: endDate,
            activityType: activityType
        )
    }
}
