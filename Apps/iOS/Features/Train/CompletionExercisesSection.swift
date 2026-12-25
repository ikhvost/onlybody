import SwiftUI

struct CompletionExercisesSection: View {
    @Environment(\.locale) private var locale
    let exercises: [WorkoutCompletionExerciseItem]
    let weightUnit: WeightUnit
    @Binding var expandedIDs: Set<UUID>
    let onHistory: ((String) -> Void)?

    var body: some View {
        if !exercises.isEmpty {
            VStack(alignment: .leading, spacing: Theme.space12) {
                MonoLabel(
                    text: locale.string(.uiCompletionExercises).uppercased(with: locale),
                    size: Theme.type13,
                    color: Theme.text3,
                    tracking: 1.0
                )

                ForEach(exercises) { item in
                    CompletionExerciseCard(
                        item: item,
                        weightUnit: weightUnit,
                        isExpanded: expandedIDs.contains(item.id),
                        onToggle: {
                            if expandedIDs.contains(item.id) {
                                expandedIDs.remove(item.id)
                            } else {
                                expandedIDs.insert(item.id)
                            }
                        },
                        onHistory: onHistory
                    )
                }
            }
        }
    }
}
