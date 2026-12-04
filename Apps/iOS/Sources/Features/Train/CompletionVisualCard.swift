import SwiftUI

struct CompletionVisualCard: View {
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let saveState: SessionSaveState
    let weightUnit: WeightUnit
    @Binding var selectedTab: CompletionVisualTab
    @Binding var selectedMuscle: MuscleGroup?
    @Binding var selectedDate: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space16) {
            HStack(spacing: Theme.space6) {
                Button {
                    selectedTab = .muscles
                } label: {
                    Text(.uiCompletionMuscles)
                        .font(Theme.fontSans(Theme.typeMeta, .semibold))
                        .foregroundStyle(selectedTab == .muscles ? Theme.accentDark : Theme.text2)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: Theme.touchSize)
                        .background(selectedTab == .muscles ? Theme.accent : Theme.surface2, in: .capsule)
                }
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityAddTraits(selectedTab == .muscles ? .isSelected : [])
                .accessibilityIdentifier("completion.tab.muscles")

                Button {
                    selectedTab = .activity
                } label: {
                    Text(.uiCompletionActivity)
                        .font(Theme.fontSans(Theme.typeMeta, .semibold))
                        .foregroundStyle(selectedTab == .activity ? Theme.accentDark : Theme.text2)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: Theme.touchSize)
                        .background(selectedTab == .activity ? Theme.accent : Theme.surface2, in: .capsule)
                }
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityAddTraits(selectedTab == .activity ? .isSelected : [])
                .accessibilityIdentifier("completion.tab.activity")
            }

            switch selectedTab {
            case .muscles:
                CompletionMusclesPanel(
                    summary: summary,
                    weightUnit: weightUnit,
                    selectedMuscle: $selectedMuscle
                )
            case .activity:
                CompletionActivityPanel(
                    summary: summary,
                    saveState: saveState,
                    selectedDate: $selectedDate
                )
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
