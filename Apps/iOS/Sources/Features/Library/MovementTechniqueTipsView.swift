import SwiftUI

struct MovementTechniqueTipsView: View {
    @Environment(\.locale) private var locale
    let tips: [LocalizedStringResource]

    var body: some View {
        if !tips.isEmpty {
            VStack(alignment: .leading, spacing: Theme.space8) {
                MonoLabel(text: locale.string(.uiTechnique), size: Theme.typeMeta, tracking: 0.8)
                    .accessibilityAddTraits(.isHeader)

                ForEach(tips.enumerated(), id: \.offset) { _, tip in
                    HStack(alignment: .top, spacing: Theme.space8) {
                        Rectangle()
                            .fill(Theme.accent)
                            .frame(width: 8, height: 8)
                            .clipShape(.rect(cornerRadius: 1))
                            .padding(.top, Theme.space6)
                            .accessibilityHidden(true)

                        Text(tip)
                            .font(Theme.fontSans(Theme.type15))
                            .foregroundStyle(Theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("movement.techniqueTips")
        }
    }
}

#if DEBUG
#Preview("Movement Technique Tips") {
    MovementTechniqueTipsView(tips: ExerciseTechniqueCatalog.tips(for: "Ab Wheel Rollout"))
        .padding(Theme.horizontalPadding)
        .background(Theme.bg)
        .preferredColorScheme(.dark)
}
#endif
