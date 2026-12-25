import SwiftUI

struct LogMuscleFreshnessMarker: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    let status: MuscleFreshnessStatus

    var body: some View {
        Group {
            if differentiateWithoutColor {
                switch status {
                case .fatigued:
                    RoundedRectangle(cornerRadius: Theme.space2)
                        .fill(Theme.muscleFreshnessFatigued)
                case .recovering:
                    RoundedRectangle(cornerRadius: Theme.space2)
                        .strokeBorder(Theme.muscleFreshnessRecovering, lineWidth: Theme.space2)
                case .ready:
                    Circle()
                        .fill(Theme.muscleFreshnessReady)
                case .untrained:
                    Circle()
                        .strokeBorder(Theme.border2, lineWidth: Theme.dividerThickness)
                }
            } else if let color = MuscleAnatomyView.color(for: status) {
                Circle()
                    .fill(color)
            } else {
                Circle()
                    .strokeBorder(Theme.border2, lineWidth: Theme.dividerThickness)
            }
        }
        .frame(width: Theme.muscleLegendMarkerSize, height: Theme.muscleLegendMarkerSize)
        .accessibilityHidden(true)
    }
}
