import SwiftUI

struct CompletionMusclesPanel: View {
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let weightUnit: WeightUnit
    @Binding var selectedMuscle: MuscleGroup?
    @State private var diagramSize: CGSize = .zero

    var body: some View {
        let diagram = summary.muscleSummary.diagram
        let activeGroups = diagram.primary + diagram.secondary

        VStack(alignment: .leading, spacing: Theme.space14) {
            HStack(spacing: Theme.space0) {
                Text(.uiFront).frame(maxWidth: .infinity)
                Text(.uiRearView).frame(maxWidth: .infinity)
            }
            .font(Theme.fontSans(Theme.typeMeta))
            .foregroundStyle(Theme.text2)

            MuscleAnatomyView(
                diagram: diagram,
                image: Image(.muscleAnatomy),
                selectedGroup: selectedMuscle
            )
            .onGeometryChange(for: CGSize.self) { proxy in
                proxy.size
            } action: { newSize in
                diagramSize = newSize
            }
            .contentShape(.rect)
            .onTapGesture { location in
                toggleMuscle(at: location, activeGroups: activeGroups)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(diagramDescription)
            .accessibilityIdentifier("completion.muscles.diagram")

            if diagram.hasHighlightedRegions {
                HStack(spacing: Theme.space16) {
                    MuscleDiagramLegendItem(title: locale.string(.uiMuscleHigherVolume), color: Theme.accent)
                    MuscleDiagramLegendItem(title: locale.string(.uiMuscleLowerVolume), color: Theme.muscleDiagramSecondary)
                }

                FlowLayout(spacing: Theme.space8) {
                    ForEach(activeGroups, id: \.self) { group in
                        ChipView(
                            label: chipTitle(for: group),
                            isActive: selectedMuscle == group,
                            isSmall: true,
                            verticalPadding: Theme.space8
                        ) {
                            selectedMuscle = selectedMuscle == group ? nil : group
                        }
                        .accessibilityIdentifier("completion.muscle.\(group.rawValue)")
                    }
                }

                if let selectedMuscle {
                    let matching = summary.exercises(targeting: selectedMuscle.rawValue)
                    VStack(alignment: .leading, spacing: Theme.space8) {
                        Text(CatalogLocalization.label(selectedMuscle.rawValue, locale: locale))
                            .font(Theme.fontSans(Theme.typeMeta, .bold))
                            .foregroundStyle(Theme.accent)

                        ForEach(matching, id: \.item.id) { entry in
                            HStack(alignment: .firstTextBaseline, spacing: Theme.space8) {
                                Text(CatalogLocalization.exercise(entry.item.exerciseName, locale: locale))
                                    .font(Theme.fontSans(Theme.typeMeta, .medium))
                                    .foregroundStyle(Theme.text)
                                Spacer(minLength: Theme.space8)
                                Text(locale.string(entry.isPrimary ? .uiCompletionPrimaryRole : .uiCompletionSupportingRole))
                                    .font(Theme.fontMono(Theme.type11))
                                    .foregroundStyle(entry.isPrimary ? Theme.accent : Theme.text3)
                            }
                            Text(exerciseSummaryLine(for: entry.item))
                                .font(Theme.fontMono(Theme.type13))
                                .foregroundStyle(Theme.text2)
                        }
                    }
                    .padding(Theme.space12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface2, in: .rect(cornerRadius: Theme.chipCornerRadius))
                    .accessibilityIdentifier("completion.muscle.detail")
                } else {
                    Text(.uiCompletionTapMuscleHint)
                        .font(Theme.fontSans(Theme.type13))
                        .foregroundStyle(Theme.text3)
                }
            } else {
                Text(.uiNoMuscleGroupsSpecified)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(Theme.text2)
            }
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

    private func toggleMuscle(at location: CGPoint, activeGroups: [MuscleGroup]) {
        let side = min(diagramSize.width, diagramSize.height)
        guard side > 0 else { return }
        let scale = side / MuscleRegionPaths.viewport
        let point = CGPoint(x: location.x / scale, y: location.y / scale)
        if let hit = activeGroups.first(where: { MuscleRegionPaths.path(for: $0).contains(point) }) {
            selectedMuscle = selectedMuscle == hit ? nil : hit
        } else {
            selectedMuscle = nil
        }
    }

    private func chipTitle(for group: MuscleGroup) -> String {
        let title = CatalogLocalization.label(group.rawValue, locale: locale)
        if let sets = summary.muscleSummary.ranked.first(where: { $0.muscle == group.rawValue })?.sets, sets > 0 {
            return "\(title) · \(sets)"
        }
        return title
    }

    private func exerciseSummaryLine(for item: WorkoutCompletionExerciseItem) -> String {
        let setsPart = locale.string(.uiCompletionSetsCount(item.setReps.count))
        let repsPart = locale.string(.uiTotalReps(item.totalReps))
        if item.totalVolumeKg > 0 {
            let volume = weightUnit.formatted(kilograms: item.totalVolumeKg, locale: locale)
            return "\(setsPart) · \(repsPart) · \(volume)"
        }
        return "\(setsPart) · \(repsPart)"
    }
}
