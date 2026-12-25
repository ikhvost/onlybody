import Foundation

extension ActiveWorkoutViewModel {
    func activityState() -> WorkoutActivityState {
        let item = items.first { $0.id == currentItemID }
        let setNumber = item.flatMap { firstIncompleteSet(for: $0) }.map { $0 + 1 }
        let name = item?.exercise.map { exercise in
            String(exercise.displayName(locale: preferences.appLanguage.resolvedLocale).prefix(100))
        }
        return WorkoutActivityState(
            exerciseName: name, setNumber: setNumber, totalSets: item?.sets, allSetsCompleted: allSetsCompleted,
            restStartedAt: restStartedAt, restDeadline: restTimer.deadline, startedAt: startedAt,
            languageIdentifier: preferences.appLanguage.locale?.identifier
        )
    }

    func publishActivity() {
        guard hasStarted, canEdit else { return }
        integrations.liveActivity?.update(activityState())
        publishWatchState()
    }
}
