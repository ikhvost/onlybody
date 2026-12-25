import SwiftUI

struct BuilderTargetPicker: View {
    @Environment(\.locale) private var locale
    let viewModel: SessionBuilderViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.sectionGap) {
                Text(.uiSelectMuscleGroups).font(Theme.fontSans(Theme.typeHeading, .bold))
                FlowLayout(spacing: Theme.space8) {
                    ForEach(ExerciseCatalog.sessionTargets, id: \.self) { muscle in
                        ChipView(label: CatalogLocalization.label(muscle, locale: locale), isActive: viewModel.targetMuscleGroups.contains(muscle)) {
                            if viewModel.targetMuscleGroups.contains(muscle) {
                                viewModel.targetMuscleGroups.removeAll { $0 == muscle }
                            } else {
                                viewModel.targetMuscleGroups.append(muscle)
                            }
                        }
                    }
                }
            }.padding(Theme.horizontalPadding)
        }
        .safeAreaInset(edge: .bottom) {
            GlassActionButton(title: locale.string(.uiDone), action: { dismiss() }, disabled: viewModel.targetMuscleGroups.isEmpty)
                .padding(Theme.cardInset).background(Theme.bg)
        }
        .foregroundStyle(Theme.text).background(Theme.bg).preferredColorScheme(.dark)
    }
}
