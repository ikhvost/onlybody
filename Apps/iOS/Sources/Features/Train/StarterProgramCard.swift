import SwiftUI

struct StarterProgramCard: View {
    @Environment(\.locale) private var locale
    let program: StarterProgram
    let isInstalling: Bool
    let isDisabled: Bool
    let action: () -> Void

    private var summary: String {
        let days = program.scheduledDays
            .map { CatalogLocalization.label($0, locale: locale) }
            .joined(separator: " · ")
        if program.workouts.count == 1 {
            return locale.string(.uiWorkoutSummary(days, program.totalExerciseCount))
        }
        return locale.string(.starterProgramWorkoutsSummary(days, program.workouts.count))
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: Theme.space12) {
                VStack(alignment: .leading, spacing: Theme.space6) {
                    Text(program.title)
                        .font(Theme.fontSans(Theme.typeCard, .bold))
                        .foregroundStyle(Theme.text)
                        .multilineTextAlignment(.leading)
                    Text(program.subtitle)
                        .font(Theme.fontSans(Theme.typeMeta))
                        .foregroundStyle(Theme.text2)
                        .multilineTextAlignment(.leading)
                    Text(summary)
                        .font(Theme.fontMono(Theme.type12, .medium))
                        .foregroundStyle(Theme.text3)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: Theme.space0)
                if isInstalling {
                    ProgressView()
                        .tint(Theme.accent)
                        .frame(width: Theme.touchSize, height: Theme.touchSize)
                } else {
                    PlusIcon(color: Theme.accent, size: Theme.type20)
                        .frame(width: Theme.touchSize, height: Theme.touchSize)
                        .background(Theme.accentDim, in: .circle)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight, alignment: .leading)
            .padding(Theme.cardInset)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(Theme.border2, lineWidth: Theme.dividerThickness)
            }
        }
        .disabled(isDisabled)
        .opacity(isDisabled && !isInstalling ? Theme.disabledControlOpacity : 1)
        .buttonStyle(PressableButtonStyle())
        .accessibilityHint(Text(.starterAddHint))
        .accessibilityIdentifier("starter.program.\(program.id)")
    }
}
