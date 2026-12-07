import SwiftUI

struct WorkoutOverviewExerciseRow: View {
    @Environment(\.locale) private var locale
    let item: WorkoutItemSnapshot
    let onExercise: (ExerciseSnapshot) -> Void

    var body: some View {
        Button { if let exercise = item.exercise { onExercise(exercise) } } label: {
            VStack(alignment: .leading, spacing: Theme.space8) {
                Text(item.exercise?.displayName(locale: locale) ?? locale.string(.uiDesignUnknownExercise))
                    .font(Theme.fontSans(Theme.typeCard, .semibold)).foregroundStyle(Theme.text)
                Text(item.isTimed ? .uiTimedMovementSummary(item.sets, item.targetReps, item.restSeconds)
                     : .uiMovementSummary(item.sets, item.targetReps, item.restSeconds))
                    .font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                if let exercise = item.exercise {
                    Text(exercise.primaryMuscleLabel(locale: locale)).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
            .padding(Theme.cardInset).background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        }
        .buttonStyle(PressableButtonStyle(animates: false)).disabled(item.exercise == nil)
        .accessibilityIdentifier("overview.exercise.\(item.id)")
    }
}
