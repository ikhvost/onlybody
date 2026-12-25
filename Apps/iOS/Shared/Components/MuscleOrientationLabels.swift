import SwiftUI

/// Centers the Front and Rear View labels directly above the heads of the retained 1254 × 1254 anatomy illustration.
struct MuscleOrientationLabels: View {
    @Environment(\.locale) private var locale
    var useMonoStyle = false

    var body: some View {
        HStack(spacing: Theme.space0) {
            if useMonoStyle {
                MonoLabel(text: locale.string(.uiFront), size: Theme.typeMeta, tracking: 0.8)
                    .frame(maxWidth: .infinity)
                MonoLabel(text: locale.string(.uiRearView), size: Theme.typeMeta, tracking: 0.8)
                    .frame(maxWidth: .infinity)
            } else {
                Text(.uiFront)
                    .frame(maxWidth: .infinity)
                Text(.uiRearView)
                    .frame(maxWidth: .infinity)
            }
        }
        .font(useMonoStyle ? nil : Theme.fontSans(Theme.typeMeta))
        .foregroundStyle(useMonoStyle ? Theme.text3 : Theme.text2)
        // Nudges both half-width centers inward from 25%/75% to align with the head axes (342px / 910px of 1254px).
        .padding(.horizontal, Theme.space14)
    }
}
