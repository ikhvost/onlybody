import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.locale) private var locale
    @State var viewModel: SettingsViewModel
    let onNotifications: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var isImportingBackup = false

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
                            SettingsKeepScreenAwakeToggle(isEnabled: $viewModel.keepsScreenAwake)
                            if viewModel.showsAppleHealth {
                                Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                                SettingsAppleHealthToggle(viewModel: viewModel)
                            }
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsNotificationsLink(action: onNotifications)
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsWeightUnitPicker(viewModel: viewModel)
                            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
                            SettingsWeeklyGoalPicker(viewModel: viewModel)
                        }

                        SettingsLanguageSection(viewModel: viewModel)

                        SettingsDataSection(viewModel: viewModel) {
                            isImportingBackup = true
                        }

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
        .background(
            ShareSheetBridge(file: viewModel.exportedFile, onComplete: viewModel.clearExportedFile)
                .allowsHitTesting(false)
        )
        .toolbar(.hidden, for: .navigationBar)
        .task(id: scenePhase) {
            if scenePhase == .active {
                await viewModel.refreshRestAlertStatus()
                viewModel.refreshAppleHealthStatus()
            }
        }
        .fileImporter(
            isPresented: $isImportingBackup,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    viewModel.prepareBackupImport(from: url)
                } else {
                    viewModel.handleImportPickerFailure()
                }
            case .failure:
                viewModel.handleImportPickerFailure()
            }
        }
        .alert(
            locale.string(.uiReplaceCurrentData),
            isPresented: Binding(
                get: { viewModel.pendingImport != nil },
                set: { if !$0 { viewModel.cancelImport() } }
            ),
            presenting: viewModel.pendingImport
        ) { _ in
            Button(locale.string(.uiReplace), role: .destructive) {
                Task { await viewModel.confirmImport() }
            }
            Button(locale.string(.uiCancel), role: .cancel) {
                viewModel.cancelImport()
            }
        } message: { pending in
            Text(locale.string(.uiBackupImportConfirmationMessage(
                viewModel.pendingImportDateText(pending.exportedAt),
                pending.workoutCount,
                pending.sessionCount
            )))
        }
        .alert(
            locale.string(.uiBackupImported),
            isPresented: Binding(
                get: { viewModel.importSuccessSummary != nil },
                set: { if !$0 { viewModel.importSuccessSummary = nil } }
            ),
            presenting: viewModel.importSuccessSummary
        ) { _ in
            Button(locale.string(.uiOkUppercase)) {
                viewModel.importSuccessSummary = nil
            }
        } message: { summary in
            Text(locale.string(.uiBackupImportedMessage(summary.workoutCount, summary.sessionCount)))
        }
        .alert(
            locale.string(.uiError),
            isPresented: Binding(
                get: { viewModel.dataErrorMessage != nil },
                set: { if !$0 { viewModel.dataErrorMessage = nil } }
            )
        ) {
            Button(locale.string(.uiOkUppercase)) {
                viewModel.dataErrorMessage = nil
            }
        } message: {
            Text(viewModel.dataErrorMessage ?? "")
        }
    }
}

#if DEBUG
#Preview("Settings — OnlyBody") {
    @Previewable @State var preferences = WorkoutPreferences()
    SettingsView(
        viewModel: SettingsViewModel(
            appName: "OnlyBody", version: "1.0", appStoreReviewURL: AppConfiguration.onlyBody.appStoreReviewURL,
            preferences: preferences, productBrand: .onlyBody, backups: PreviewBackupRepository(),
            healthWorkouts: PreviewHealthWorkoutClient()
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
            appName: "OnlyWeights", version: "1.0", appStoreReviewURL: AppConfiguration.onlyWeights.appStoreReviewURL,
            preferences: preferences, productBrand: .onlyWeights, backups: PreviewBackupRepository(),
            healthWorkouts: PreviewHealthWorkoutClient()
        ),
        onNotifications: {}
    )
    .environment(\.locale, preferences.appLanguage.resolvedLocale)
    .preferredColorScheme(.dark)
}
#endif
