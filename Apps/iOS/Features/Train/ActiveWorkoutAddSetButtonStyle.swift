import SwiftUI

/// An unfilled action that brightens on touch or pointer hover without moving its hit area.
struct ActiveWorkoutAddSetButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        let isHighlighted = isEnabled && (configuration.isPressed || isHovered)
        configuration.label
        .font(Theme.fontSans(Theme.typeBody, .medium))
        .foregroundStyle(isHighlighted ? Theme.text : Theme.text2)
        .padding(.horizontal, Theme.space15)
        .frame(minWidth: Theme.touchSize, minHeight: Theme.buttonHeight)
        .overlay {
            Capsule()
                .stroke(isHighlighted ? Theme.text : Theme.border2, lineWidth: Theme.dividerThickness)
        }
        .contentShape(.capsule)
        .onHover { isHovered = $0 }
        .animation(reduceMotion ? nil : Theme.setAddHighlightAnimation, value: isHighlighted)
    }
}
