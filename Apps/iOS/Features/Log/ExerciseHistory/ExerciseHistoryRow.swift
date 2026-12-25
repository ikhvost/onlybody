import SwiftUI

struct ExerciseHistoryRow: View {
    let entry: ExerciseHistoryEntry
    let weightText: (Double?) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space12) {
            VStack(alignment: .leading, spacing: Theme.space4) {
                Text(entry.date, format: Date.FormatStyle(date: .abbreviated, time: .shortened))
                    .font(Theme.fontSans(Theme.typeCard, .bold))
                    .foregroundStyle(Theme.text)
                    .accessibilityIdentifier("exerciseHistory.date")
                Text(entry.workoutName)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(Theme.text2)
            }
            ForEach(entry.items) { item in
                VStack(alignment: .leading, spacing: Theme.space8) {
                    ForEach(item.setReps.indices, id: \.self) { index in
                        HStack {
                            Text(.uiSetNumber(index + 1))
                                .foregroundStyle(Theme.text2)
                            Spacer()
                            Text(item.isTimed
                                ? .uiSecondsCount(item.setReps[index])
                                : .uiRepsCount(item.setReps[index]))
                                .foregroundStyle(Theme.text)
                            Text("· \(weightText(item.weightForSet(at: index)))")
                                .foregroundStyle(Theme.accent)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("exerciseHistory.set.\(index)")
                    }
                }
                .font(Theme.fontMono(Theme.typeMeta))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.space16)
        .background(Theme.surface)
        .clipShape(.rect(cornerRadius: Theme.cornerRadius))
    }
}
