import SwiftUI

struct SettingsWeeklyGoalPicker: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        Menu {
            Picker(locale.string(.uiWeeklyGoal), selection: $viewModel.weeklyStreakGoal) {
                ForEach(viewModel.weeklyGoalOptions, id: \.self) { days in
                    Text(locale.string(.uiWeeklyGoalOption(days))).tag(days)
                }
            }
        } label: {
            HStack(spacing: Theme.space12) {
                Text(.uiWeeklyGoal)
                    .font(Theme.fontSans(Theme.typeBody, .medium))
                    .foregroundStyle(Theme.text)
                Spacer()
                Text(locale.string(.uiWeeklyGoalOption(viewModel.weeklyStreakGoal)))
                    .font(Theme.fontMono(Theme.typeMeta))
                    .foregroundStyle(Theme.accent)
                ChevronIcon(color: Theme.text3, size: Theme.type16)
                    .rotationEffect(.degrees(90))
            }
            .frame(minHeight: Theme.space44)
            .padding(Theme.space16)
            .contentShape(.rect)
        }
        .accessibilityLabel(locale.string(.uiWeeklyGoal))
        .accessibilityValue(locale.string(.uiWeeklyGoalOption(viewModel.weeklyStreakGoal)))
        .accessibilityIdentifier("settings.weeklyGoal")
    }
}
