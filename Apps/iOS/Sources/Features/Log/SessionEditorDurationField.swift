import SwiftUI

struct SessionEditorDurationField: View {
    let title: String
    @Binding var text: String
    let isValid: Bool
    let field: SessionEditorField
    let identifier: String
    var focusedField: FocusState<SessionEditorField?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space6) {
            Text(title)
                .font(Theme.fontSans(Theme.type12))
                .foregroundStyle(Theme.text3)

            TextField(title, text: $text)
                .keyboardType(.numberPad)
                .focused(focusedField, equals: field)
                .font(Theme.fontMono(Theme.typeCard))
                .multilineTextAlignment(.center)
                .textFieldStyle(.plain)
                .frame(maxWidth: .infinity, minHeight: Theme.stepSize)
                .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.buttonRadius)
                        .stroke(isValid ? Theme.border2 : Theme.danger)
                }
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
        }
    }
}
