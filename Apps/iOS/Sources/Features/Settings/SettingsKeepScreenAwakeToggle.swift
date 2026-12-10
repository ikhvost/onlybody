import SwiftUI

struct SettingsKeepScreenAwakeToggle: View {
    @Binding var isEnabled: Bool

    var body: some View {
        Toggle(isOn: $isEnabled) {
            VStack(alignment: .leading, spacing: Theme.space4) {
                Text(.uiKeepScreenAwake)
                    .font(Theme.fontSans(Theme.typeBody, .medium))
                    .foregroundStyle(Theme.text)
                Text(.uiPreventScreenLockDuringActiveWorkouts)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(Theme.text2)
            }
        }
        .toggleStyle(.switch)
        .tint(Theme.accent)
        .frame(minHeight: Theme.space44)
        .padding(Theme.space16)
        .accessibilityIdentifier("settings.keepScreenAwake")
    }
}
