import Foundation

extension ActiveWorkoutViewModel {
    func syncSessionToAppleHealth(_ session: SessionSnapshot) async {
        guard !watchRecordedHealthWorkout else { return }
        guard preferences.isAppleHealthEnabled, let healthWorkouts = integrations.healthWorkouts else { return }
        let record = HealthWorkoutRecord.make(
            session: session,
            startedAt: startedAt,
            activityType: integrations.healthActivityType
        )
        try? await healthWorkouts.saveWorkout(record)
    }
}
