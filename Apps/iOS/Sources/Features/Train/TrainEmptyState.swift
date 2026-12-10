import SwiftUI

struct TrainEmptyState: View {
    @Environment(\.locale) private var locale
    let programs: [StarterProgram]
    var installingProgramID: String?
    var errorMessage: String?
    var onSelectProgram: (StarterProgram) -> Void = { _ in }
    var onCreate: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.sectionGap) {
                VStack(alignment: .leading, spacing: Theme.space6) {
                    Text(.starterProgramsTitle)
                        .font(Theme.fontSans(Theme.typeCard, .bold))
                        .foregroundStyle(Theme.text)
                    Text(.starterProgramsSubtitle)
                        .font(Theme.fontSans(Theme.typeMeta))
                        .foregroundStyle(Theme.text2)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(Theme.fontSans(Theme.typeMeta))
                        .foregroundStyle(Theme.danger)
                        .accessibilityIdentifier("starter.error")
                }

                VStack(spacing: Theme.space12) {
                    ForEach(programs) { program in
                        StarterProgramCard(
                            program: program,
                            isInstalling: installingProgramID == program.id,
                            isDisabled: installingProgramID != nil,
                            action: { onSelectProgram(program) }
                        )
                    }
                }

                VStack(alignment: .leading, spacing: Theme.space12) {
                    MonoLabel(
                        text: locale.string(.starterOrBuildYourOwn),
                        size: Theme.typeMeta,
                        color: Theme.text3,
                        tracking: 0.8
                    )
                    PrimaryButton(
                        title: locale.string(.uiCreateWorkout),
                        action: onCreate,
                        disabled: installingProgramID != nil
                    )
                    .accessibilityIdentifier("workout.create.empty")
                }
            }
            .padding(Theme.horizontalPadding)
        }
        .scrollIndicators(.hidden)
    }
}
