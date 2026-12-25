import SwiftUI

struct SettingsAppleHealthToggle: View {
    let viewModel: SettingsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space0) {
            Toggle(
                isOn: Binding(
                    get: { viewModel.isAppleHealthEnabled },
                    set: { enabled in Task { await viewModel.setAppleHealthEnabled(enabled) } }
                )
            ) {
                VStack(alignment: .leading, spacing: Theme.space4) {
                    Text(.uiAppleHealth)
                        .font(Theme.fontSans(Theme.typeBody, .medium))
                        .foregroundStyle(Theme.text)
                    Text(.uiSaveCompletedWorkoutsToAppleHealth)
                        .font(Theme.fontSans(Theme.typeMeta))
                        .foregroundStyle(Theme.text2)
                }
            }
            .toggleStyle(.switch)
            .tint(Theme.accent)
            .disabled(viewModel.isUpdatingAppleHealth)
            .frame(minHeight: Theme.space44)
            .padding(Theme.space16)
            .accessibilityIdentifier("settings.appleHealth")

            if viewModel.showsAppleHealthSettings {
                VStack(alignment: .leading, spacing: Theme.space6) {
                    Text(.uiAppleHealthAccessIsOff)
                        .font(Theme.fontSans(Theme.typeMeta))
                        .foregroundStyle(Theme.text2)
                    Button {
                        Task { await viewModel.showSystemSettings() }
                    } label: {
                        Text(.uiOpenIosSettings)
                            .font(Theme.fontSans(Theme.typeMeta))
                            .foregroundStyle(Theme.accent)
                            .frame(minHeight: Theme.touchSize)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.appleHealthSettings")
                }
                .padding(.horizontal, Theme.space16)
                .padding(.bottom, Theme.space12)
            }
        }
    }
}
