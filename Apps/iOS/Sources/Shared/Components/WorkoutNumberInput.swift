import SwiftUI

/// Large numeric editing surface; validation and committed values belong to the owning screen model.
struct WorkoutNumberInput: View {
    let title: String
    let identifier: String
    @Binding var text: String
    var isDecimal = false
    var editingID = ""
    let hasError: Bool
    let canDecrease: Bool
    let onDecrease: () -> Void
    let onIncrease: () -> Void
    /// Reports focus transitions so the owning model can manage numeric replacement.
    var onEditingChanged: (Bool) -> Void = { _ in }
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space12) {
            Text(title).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                .accessibilityIdentifier("number.\(identifier).title")
            HStack(spacing: Theme.space12) {
                Button { dismissKeyboard(); onDecrease() } label: {
                    Text("−").font(Theme.fontSans(Theme.typeCard))
                        .frame(width: Theme.stepSize, height: Theme.stepSize)
                        .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .disabled(!canDecrease || hasError).buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityLabel(Text(.uiDecrease(title)))
                .accessibilityIdentifier("stepper.\(identifier).decrease")
                NumericTextField(
                    title: title,
                    text: Binding(get: { text }, set: { if focused { text = $0 } }),
                    isDecimal: isDecimal,
                    prompt: Text(title).foregroundStyle(Theme.text3)
                )
                    .focused($focused)
                    .onSubmit { if !hasError { dismissKeyboard() } }
                    .font(Theme.fontMono(Theme.typeNumber, .medium)).multilineTextAlignment(.center)
                    .frame(minHeight: Theme.stepSize)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(hasError ? Theme.danger : focused ? Theme.accent : Theme.border2)
                            .frame(height: Theme.dividerThickness)
                    }
                    .accessibilityLabel(title).accessibilityIdentifier("stepper.\(identifier).value")
                Button { dismissKeyboard(); onIncrease() } label: {
                    Text("+").font(Theme.fontSans(Theme.typeCard))
                        .frame(width: Theme.stepSize, height: Theme.stepSize)
                        .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .disabled(hasError).buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityLabel(Text(.uiIncrease(title)))
                .accessibilityIdentifier("stepper.\(identifier).increase")
            }
            if hasError {
                Text(.uiDesignNumberError).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.danger)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .padding(Theme.cardInset).foregroundStyle(Theme.text)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .background(KeyboardOutsideTapBridge(isEnabled: focused, onDismiss: dismissKeyboard).allowsHitTesting(false))
        .onChange(of: focused) { _, isFocused in onEditingChanged(isFocused) }
        .onChange(of: editingID) { _, _ in dismissKeyboard() }
        .onDisappear(perform: dismissKeyboard)
    }

    private func dismissKeyboard() {
        focused = false
        onEditingChanged(false)
    }
}
