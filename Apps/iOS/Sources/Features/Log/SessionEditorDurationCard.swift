import SwiftUI

struct SessionEditorDurationCard: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SessionEditorViewModel
    var focusedField: FocusState<SessionEditorField?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space12) {
            MonoLabel(text: locale.string(.uiDuration), size: Theme.typeMeta, color: Theme.text2, tracking: 0.8)

            HStack(spacing: Theme.space12) {
                SessionEditorDurationField(
                    title: locale.string(.uiDurationMinutes),
                    text: $viewModel.minutesText,
                    isValid: viewModel.isMinutesValid,
                    field: .minutes,
                    identifier: "sessionEditor.minutes",
                    focusedField: focusedField
                )
                SessionEditorDurationField(
                    title: locale.string(.uiDurationSeconds),
                    text: $viewModel.secondsText,
                    isValid: viewModel.isSecondsValid,
                    field: .seconds,
                    identifier: "sessionEditor.seconds",
                    focusedField: focusedField
                )
            }

            if !viewModel.isMinutesValid || !viewModel.isSecondsValid {
                Text(.uiDesignNumberError)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(Theme.danger)
            }
        }
        .padding(Theme.cardInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .strokeBorder(Theme.border, lineWidth: Theme.dividerThickness)
        }
    }
}
