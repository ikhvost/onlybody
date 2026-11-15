import SwiftUI

struct WorkoutMuscleSummaryView: View {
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
                    MuscleDiagramLegendItem(title: String(localized: .uiMuscleHigherVolume), color: Theme.accent)
                    MuscleDiagramLegendItem(title: String(localized: .uiMuscleLowerVolume), color: Theme.muscleDiagramSecondary)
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
        var parts = [String(localized: .uiMuscleGroupsFrontAndBackViews)]
        if !summary.higherVolume.isEmpty {
            parts.append(String(localized: .uiMuscleHigherVolume) + ": "
                + summary.higherVolume.map { CatalogLocalization.label($0) }.joined(separator: ", "))
        }
        if !summary.lowerVolume.isEmpty {
            parts.append(String(localized: .uiMuscleLowerVolume) + ": "
                + summary.lowerVolume.map { CatalogLocalization.label($0) }.joined(separator: ", "))
        }
        if !summary.diagram.hasHighlightedRegions {
            parts.append(String(localized: .uiNoMuscleGroupsSpecified))
        }
        return parts.joined(separator: ". ")
    }
}
