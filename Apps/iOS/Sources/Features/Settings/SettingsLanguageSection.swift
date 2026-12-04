import SwiftUI

struct SettingsLanguageSection: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        SettingsSection(title: locale.string(.uiGeneral)) {
            Menu {
                Picker(locale.string(.uiLanguage), selection: $viewModel.appLanguage) {
                    ForEach(AppLanguage.allCases, id: \.self) { language in
                        Text(verbatim: language.title(locale: locale))
                            .tag(language)
                            .accessibilityIdentifier("settings.language.\(language.rawValue)")
                    }
                }
            } label: {
                HStack(spacing: Theme.space12) {
                    Text(.uiLanguage)
                        .font(Theme.fontSans(Theme.typeBody, .medium))
                        .foregroundStyle(Theme.text)
                    Spacer()
                    Text(verbatim: viewModel.appLanguage.title(locale: locale))
                        .font(Theme.fontSans(Theme.typeMeta))
                        .foregroundStyle(Theme.accent)
                    ChevronIcon(color: Theme.text3, size: Theme.type16)
                        .rotationEffect(.degrees(90))
                }
                .frame(minHeight: Theme.touchSize)
                .padding(Theme.space16)
                .contentShape(.rect)
            }
            .accessibilityLabel(Text(.uiLanguage))
            .accessibilityValue(Text(verbatim: viewModel.appLanguage.title(locale: locale)))
            .accessibilityIdentifier("settings.language")
        }
    }
}
