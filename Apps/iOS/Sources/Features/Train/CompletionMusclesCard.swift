import SwiftUI

struct CompletionMusclesCard: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary

    var body: some View {
        let diagram = summary.muscleSummary.diagram

        if diagram.hasHighlightedRegions {
            VStack(alignment: .leading, spacing: Theme.space14) {
                Text(.uiWorkoutMuscles)
                    .font(Theme.fontSans(Theme.typeCard, .bold))
                    .foregroundStyle(Theme.text)

                HStack(spacing: Theme.space0) {
                    Text(.uiFront).frame(maxWidth: .infinity)
                    Text(.uiRearView).frame(maxWidth: .infinity)
                }
                .font(Theme.fontSans(Theme.typeMeta))
                .foregroundStyle(Theme.text2)

                MuscleAnatomyView(diagram: diagram, image: Image(.muscleAnatomy))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(diagramDescription)
                    .accessibilityIdentifier("completion.muscles.diagram")

                VStack(alignment: .leading, spacing: Theme.space8) {
                    if !summary.muscleSummary.higherVolume.isEmpty {
                        MuscleDiagramLegendItem(
                            title: legendTitle(prefix: locale.string(.uiMuscleHigherVolume), muscles: summary.muscleSummary.higherVolume),
                            color: Theme.accent
                        )
                    }
                    if !summary.muscleSummary.lowerVolume.isEmpty {
                        MuscleDiagramLegendItem(
                            title: legendTitle(prefix: locale.string(.uiMuscleLowerVolume), muscles: summary.muscleSummary.lowerVolume),
                            color: Theme.muscleDiagramSecondary,
                            isSecondary: true
                        )
                    }
                }
            }
            .padding(Theme.cardInset)
            .frame(maxWidth: Theme.muscleDiagramMaximumWidth)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .strokeBorder(Theme.border, lineWidth: 1)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var diagramDescription: String {
        var parts = [locale.string(.uiMuscleGroupsFrontAndBackViews)]
        if !summary.muscleSummary.higherVolume.isEmpty {
            parts.append(locale.string(.uiMuscleHigherVolume) + ": "
                + summary.muscleSummary.higherVolume.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", "))
        }
        if !summary.muscleSummary.lowerVolume.isEmpty {
            parts.append(locale.string(.uiMuscleLowerVolume) + ": "
                + summary.muscleSummary.lowerVolume.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", "))
        }
        return parts.joined(separator: ". ")
    }

    private func legendTitle(prefix: String, muscles: [String]) -> String {
        guard differentiateWithoutColor, !muscles.isEmpty else { return prefix }
        let names = muscles.map { CatalogLocalization.label($0, locale: locale) }.joined(separator: ", ")
        return "\(prefix): \(names)"
    }
}
