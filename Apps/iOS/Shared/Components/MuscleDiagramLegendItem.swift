import SwiftUI

struct MuscleDiagramLegendItem: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    let title: String
    let color: Color
    var isSecondary = false

    var body: some View {
        HStack(spacing: Theme.space6) {
            Group {
                if differentiateWithoutColor && isSecondary {
                    RoundedRectangle(cornerRadius: Theme.space2)
                        .strokeBorder(color, lineWidth: Theme.space2)
                } else {
                    Rectangle()
                        .fill(color)
                        .clipShape(.rect(cornerRadius: Theme.space2))
                }
            }
            .frame(width: Theme.muscleLegendMarkerSize, height: Theme.muscleLegendMarkerSize)
            Text(title)
                .font(Theme.fontSans(Theme.typeMeta))
                .foregroundStyle(Theme.text2)
        }
    }
}
