import SwiftUI

struct SettingsWeightUnitPicker: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        Menu {
            Picker(locale.string(.uiWeightUnits), selection: $viewModel.weightUnit) {
                ForEach(viewModel.weightUnits, id: \.self) { unit in
                    Text(unit.title(locale: locale)).tag(unit)
                }
            }
        } label: {
            HStack(spacing: Theme.space12) {
                Text(.uiWeightUnits)
                    .font(Theme.fontSans(Theme.typeBody, .medium))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(viewModel.weightUnit.rawValue)
                    .font(Theme.fontMono(Theme.typeMeta))
                    .foregroundStyle(Theme.accent)
                ChevronIcon(color: Theme.text3, size: Theme.type16)
                    .rotationEffect(.degrees(90))
            }
            .frame(minHeight: Theme.space44)
            .padding(Theme.space16)
            .contentShape(.rect)
        }
        .accessibilityLabel(locale.string(.uiWeightUnits))
        .accessibilityValue(viewModel.weightUnit.title(locale: locale))
        .accessibilityIdentifier("settings.weightUnit")
    }
}
