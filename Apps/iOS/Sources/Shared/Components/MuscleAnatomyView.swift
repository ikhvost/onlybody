import SwiftUI

/// One generated reference with deterministic, independently selectable muscle regions.
struct MuscleAnatomyView: View {
    private let layers: [(group: MuscleGroup, color: Color)]
    let image: Image

    init(diagram: MuscleDiagram, image: Image) {
        self.image = image
        self.layers = diagram.secondary.map { ($0, Theme.muscleDiagramSecondary) }
            + diagram.primary.map { ($0, Theme.accent) }
    }

    init(
        volumeSummary: MuscleVolumeSummary,
        highlightedMuscle: MuscleGroup? = nil,
        image: Image
    ) {
        self.image = image
        let sorted = volumeSummary.entries.sorted { lhs, rhs in
            if lhs.intensity != rhs.intensity {
                return lhs.intensity < rhs.intensity
            }
            return lhs.muscle.rawValue < rhs.muscle.rawValue
        }
        self.layers = sorted.compactMap { entry in
            guard let baseColor = Self.color(for: entry.intensity) else { return nil }
            let isDimmed = highlightedMuscle != nil && highlightedMuscle != entry.muscle
            let color = isDimmed ? baseColor.opacity(Theme.muscleHeatmapDimmedOpacity) : baseColor
            return (entry.muscle, color)
        }
    }

    var body: some View {
        image
            .resizable()
            .scaledToFit()
            .colorMultiply(Theme.muscleDiagramNeutral)
            .overlay {
                Canvas { context, size in
                    context.scaleBy(
                        x: size.width / MuscleRegionPaths.viewport,
                        y: size.height / MuscleRegionPaths.viewport
                    )
                    for layer in layers {
                        context.fill(MuscleRegionPaths.path(for: layer.group), with: .color(layer.color))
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

    static func color(for intensity: MuscleVolumeIntensity) -> Color? {
        switch intensity {
        case .none: nil
        case .supporting: Theme.muscleDiagramSecondary
        case .low: Theme.muscleHeatmapLow
        case .medium: Theme.muscleHeatmapMedium
        case .high: Theme.accent
        }
    }
}
