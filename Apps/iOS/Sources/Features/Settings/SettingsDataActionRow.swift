import SwiftUI

struct SettingsDataActionRow: View {
    let title: String
    var badge: String?
    let identifier: String
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.space12) {
                Text(title)
                    .font(Theme.fontSans(Theme.typeBody, .medium))
                    .foregroundStyle(Theme.text)
                Spacer(minLength: Theme.space8)
                if let badge {
                    MonoLabel(text: badge, size: Theme.typeMeta, color: Theme.text2, tracking: 0.5)
                }
                ChevronIcon(color: Theme.text2, size: Theme.type18)
            }
            .frame(minHeight: Theme.touchSize)
            .padding(Theme.space16)
            .contentShape(.rect)
            .opacity(isDisabled ? Theme.disabledControlOpacity : 1)
        }
        .buttonStyle(PressableButtonStyle(animates: false))
        .disabled(isDisabled)
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
    }
}
