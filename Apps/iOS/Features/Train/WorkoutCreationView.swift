import SwiftUI

struct WorkoutCreationView: View {
    @Environment(\.locale) private var locale
    let onManual: () -> Void
    let onSmart: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: Theme.space0) {
            NavBarView(title: locale.string(.uiNewSession)) {
                Button { dismiss() } label: { ChevronIcon(isBack: true).frame(width: Theme.touchSize, height: Theme.touchSize) }
                    .accessibilityLabel(Text(.uiBack))
            }
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.sectionGap) {
                    Text(.uiDesignChooseMethod).font(Theme.fontSans(Theme.typeHeading, .bold))
                    WorkoutCreationChoice(title: locale.string(.uiDesignManual),
                                          hint: locale.string(.uiDesignManualHint), action: onManual)
                        .accessibilityIdentifier("creation.manual")
                    WorkoutCreationChoice(title: locale.string(.uiDesignSmart),
                                          hint: locale.string(.uiDesignSmartHint), action: onSmart)
                        .accessibilityIdentifier("creation.smart")
                }.padding(Theme.horizontalPadding)
            }.scrollIndicators(.hidden)
        }
        .foregroundStyle(Theme.text).background(Theme.bg)
        .toolbar(.hidden, for: .navigationBar)
        .background(BackSwipeBridge().allowsHitTesting(false))
    }
}
