import SwiftUI

/// One generated reference with deterministic, independently selectable muscle regions.
struct MuscleAnatomyView: View {
    let diagram: MuscleDiagram
    let image: Image
    var selectedGroup: MuscleGroup?

    var body: some View {
        image
            .resizable()
            .scaledToFit()
            .colorMultiply(Theme.muscleDiagramNeutral)
            .overlay {
                Canvas { context, size in
                    context.scaleBy(x: size.width / MuscleRegionPaths.viewport, y: size.height / MuscleRegionPaths.viewport)
                    let dimUnselected = selectedGroup != nil
                    for group in diagram.secondary where group != selectedGroup {
                        let color = dimUnselected
                            ? Theme.muscleDiagramSecondary.opacity(Theme.completionDimmedRegionOpacity)
                            : Theme.muscleDiagramSecondary
                        context.fill(MuscleRegionPaths.path(for: group), with: .color(color))
                    }
                    for group in diagram.primary where group != selectedGroup {
                        let color = dimUnselected
                            ? Theme.accent.opacity(Theme.completionDimmedRegionOpacity)
                            : Theme.accent
                        context.fill(MuscleRegionPaths.path(for: group), with: .color(color))
                    }
                    if let selectedGroup {
                        context.fill(MuscleRegionPaths.path(for: selectedGroup), with: .color(Theme.accent))
                    }
                }
                .mask { image.resizable().scaledToFit() }
                .blendMode(.color)
                .accessibilityHidden(true)
            }
            .compositingGroup()
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
    }
}
