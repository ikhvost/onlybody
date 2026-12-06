import SwiftUI

struct WorkoutMuscleSummaryView: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let summary: WorkoutMuscleSummary
    var identifier = "overview.muscles"

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space16) {
            Text(.uiWorkoutMuscles).font(Theme.fontSans(Theme.typeCard, .bold))
                .accessibilityIdentifier(identifier)
            HStack(spacing: Theme.space0) {
                Text(.uiFront).frame(maxWidth: .infinity)
                Text(.uiRearView).frame(maxWidth: .infinity)
            }.font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
            ZStack {
                MuscleAnatomyView(diagram: summary.diagram, image: Image(.muscleAnatomy))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(diagramDescription)
            .accessibilityIdentifier(identifier + ".diagram")
            if summary.diagram.hasHighlightedRegions {
                VStack(alignment: .leading, spacing: Theme.space8) {
                    MuscleDiagramLegendItem(
                        title: legendTitle(prefix: locale.string(.uiMuscleHigherVolume), muscles: summary.higherVolume),
                        color: Theme.accent
                    )
                    MuscleDiagramLegendItem(
                        title: legendTitle(prefix: locale.string(.uiMuscleLowerVolume), muscles: summary.lowerVolume),
                        color: Theme.muscleDiagramSecondary,
                        isSecondary: true
                    )
                }
            } else {
                Text(summary.totalSets == 0 ? .uiMuscleAddExercises : .uiNoMuscleGroupsSpecified)
                    .foregroundStyle(Theme.text2)
            }
            if summary.missingExercises > 0 { Text(.uiDesignMissingExercises).foregroundStyle(Theme.text2) }
        }
        .font(Theme.fontSans(Theme.typeBody))
        .foregroundStyle(Theme.text)
        .padding(Theme.cardInset)
        .frame(maxWidth: Theme.muscleDiagramMaximumWidth)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius).strokeBorder(Theme.border, lineWidth: 1)
        }
        .frame(maxWidth: .infinity)
    }

    private var diagramDescription: String {
        var parts = [locale.string(.uiMuscleGroupsFrontAndBackViews)]
        if !summary.higherVolume.isEmpty {
            parts.append(locale.string(.uiMuscleHigherVolume) + ": "
                + summary.higherVolume.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", "))
        }
        if !summary.lowerVolume.isEmpty {
            parts.append(locale.string(.uiMuscleLowerVolume) + ": "
                + summary.lowerVolume.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", "))
        }
        if !summary.diagram.hasHighlightedRegions {
            parts.append(locale.string(.uiNoMuscleGroupsSpecified))
        }
        return parts.joined(separator: ". ")
    }

    private func legendTitle(prefix: String, muscles: [String]) -> String {
        guard differentiateWithoutColor, !muscles.isEmpty else { return prefix }
        let names = muscles.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", ")
        return "\(prefix): \(names)"
    }
}
