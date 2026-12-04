import SwiftUI

struct BuilderSmartInfo: View {
    @Environment(\.locale) private var locale
    @Bindable var viewModel: SessionBuilderViewModel

    var body: some View {
        if viewModel.mode == .smart {
            VStack(alignment: .leading, spacing: Theme.space4) {
                Text(.uiAutoSelectedMovements)
                    .font(Theme.fontSans(Theme.typeMeta, .bold))
                    .foregroundStyle(Theme.text)

                Text(smartInfoDescription)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(Theme.text2)
                    .lineSpacing(4)
            }
            .padding(Theme.space14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface)
            .clipShape(.rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(Theme.border, lineWidth: 1)
            }
            .padding(.horizontal, Theme.horizontalPadding)
            .padding(.top, Theme.space14)
        }
    }
    private var smartInfoDescription: String {
        if viewModel.isDailySmart { return locale.string(.smartDailyHint) }
        if viewModel.targetMuscleGroups.isEmpty {
            return locale.string(.uiSmartDescription)
        }

        let formatted = viewModel.targetMuscleGroups.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", ")
        return locale.string(.uiSmartDescriptionTargets(formatted))
    }
}
