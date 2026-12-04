import SwiftUI

struct SettingsView: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SettingsViewModel
    let onNotifications: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: Theme.space0) {
                NavBarView(title: locale.string(.uiSettings)) {
                    Button {
                        dismiss()
                    } label: {
                        ChevronIcon(isBack: true, color: Theme.text, size: Theme.type18, inset: 8)
                            .frame(width: Theme.space44, height: Theme.space44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.glass).buttonBorderShape(.circle)
                    .accessibilityLabel(locale.string(.uiBackToTraining))
                    .accessibilityIdentifier("settings.back")
                } trailing: {
                    Color.clear
                        .frame(width: Theme.space44, height: Theme.space44)
                        .accessibilityHidden(true)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.space28) {
                        SettingsSection(title: locale.string(.uiTraining)) {
                            SettingsSoundToggle(isEnabled: $viewModel.isTimerSoundEnabled)
                            if viewModel.showsRestAlertSettings {
                                Button {
                                    Task { await viewModel.showNotificationSettings() }
                                } label: {
                                    Text(.uiEnableLockScreenRestSound)
                                        .font(Theme.fontSans(Theme.typeMeta))
                                        .foregroundStyle(Theme.accent)
                                        .frame(minHeight: Theme.touchSize)
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, Theme.cardInset)
                            }
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsNotificationsLink(action: onNotifications)
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsWeightUnitPicker(viewModel: viewModel)
                        }

                        SettingsLanguageSection(viewModel: viewModel)

                        SettingsSection(title: locale.string(.uiSupport)) {
                            SettingsRow(
                                title: locale.string(.uiSendFeedback),
                                identifier: "settings.feedback",
                                destination: viewModel.feedbackURL,
                                destinationDescription: .uiOpensEmailApp
                            )
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsRow(
                                title: locale.string(.uiRateApp),
                                identifier: "settings.rate",
                                destination: viewModel.appStoreReviewURL,
                                destinationDescription: .uiOpensAppStore
                            )
                        }

                        SettingsSection(title: locale.string(.uiLegal)) {
                            SettingsRow(
                                title: locale.string(.uiPrivacyPolicy),
                                identifier: "settings.privacy",
                                destination: viewModel.privacyPolicyURL
                            )
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsRow(
                                title: locale.string(.uiTermsOfUse),
                                identifier: "settings.terms",
                                destination: viewModel.termsOfUseURL
                            )
                        }

                        VStack(spacing: Theme.space6) {
                            Text(viewModel.appName)
                                .font(Theme.fontSans(Theme.typeMeta, .bold))
                                .foregroundStyle(Theme.text2)
                            Text(locale.string(.uiVersion(viewModel.version)))
                                .font(Theme.fontMono(Theme.typeMeta))
                                .foregroundStyle(Theme.text3)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, Theme.space16)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("settings.version")
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.vertical, Theme.space28)
                }
                .scrollIndicators(.hidden)
            }
        }
        .background(BackSwipeBridge().allowsHitTesting(false))
        .toolbar(.hidden, for: .navigationBar)
        .task(id: scenePhase) {
            if scenePhase == .active { await viewModel.refreshRestAlertStatus() }
        }
    }
}

#if DEBUG
#Preview("Settings — OnlyBody") {
    @Previewable @State var preferences = WorkoutPreferences()
    SettingsView(
        viewModel: SettingsViewModel(
            appName: "OnlyBody", version: "1.0", appStoreReviewURL: AppConfiguration.onlyBody.appStoreReviewURL, preferences: preferences
        ),
        onNotifications: {}
    )
    .environment(\.locale, preferences.appLanguage.resolvedLocale)
    .preferredColorScheme(.dark)
}

#Preview("Settings — OnlyWeights") {
    @Previewable @State var preferences = WorkoutPreferences()
    SettingsView(
        viewModel: SettingsViewModel(
            appName: "OnlyWeights", version: "1.0", appStoreReviewURL: AppConfiguration.onlyWeights.appStoreReviewURL, preferences: preferences
        ),
        onNotifications: {}
    )
    .environment(\.locale, preferences.appLanguage.resolvedLocale)
    .preferredColorScheme(.dark)
}
#endif
