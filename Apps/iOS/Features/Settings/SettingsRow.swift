import SwiftUI

/// Opens a configured link or shows an unavailable destination.
struct SettingsRow: View {
    @Environment(\.locale) private var locale
    let title: String
    let identifier: String
    var destination: URL?
    var destinationDescription: LocalizedStringResource = .uiOpensInBrowser
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let destination {
                openURL(destination)
            }
        } label: {
            HStack(spacing: Theme.space16) {
                Text(title)
                    .font(Theme.fontSans(Theme.typeBody, .medium))
                    .foregroundStyle(Theme.text)
                Spacer(minLength: Theme.space8)
                if destination != nil {
                    ChevronIcon(color: Theme.text2, size: Theme.type18)
                } else {
                    MonoLabel(text: locale.string(.uiSoon), size: Theme.typeMeta, color: Theme.text2, tracking: 0.5)
                }
            }
            .frame(minHeight: Theme.touchSize)
            .padding(Theme.space16)
            .contentShape(.rect)
        }
        .buttonStyle(PressableButtonStyle(animates: false))
        .disabled(destination == nil)
        .accessibilityLabel(title)
        .accessibilityValue(locale.string(destination == nil ? .uiComingSoon : destinationDescription))
        .accessibilityIdentifier(identifier)
    }
}
