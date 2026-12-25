import SwiftUI

struct LibraryExerciseRow: View {
    @Environment(\.locale) private var locale
    let exercise: ExerciseSnapshot
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.space10) {
                VStack(alignment: .leading, spacing: Theme.space2) {
                    Text(exercise.displayName(locale: locale))
                        .font(Theme.fontSans(Theme.typeCard, .bold))
                        .foregroundStyle(Theme.text)

                    MonoLabel(
                        text: "\(exercise.primaryMuscleLabel(locale: locale)) · \(exercise.equipmentLabel(locale: locale))",
                        size: Theme.typeMeta,
                        color: Theme.text3,
                        tracking: 0.3
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                ChevronIcon(color: Theme.text3, size: Theme.typeMeta)
            }
            .padding(.horizontal, Theme.horizontalPadding)
            .padding(.vertical, Theme.cardInset)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle(animates: false))
        .accessibilityIdentifier("library.exercise.\(exercise.name)")
    }
}
