import SwiftUI

struct CompletionRecordsSection: View {
    @Environment(\.locale) private var locale
    let records: [WorkoutCompletionRecord]
    let weightUnit: WeightUnit
    let onSelectExercise: (String) -> Void

    var body: some View {
        if !records.isEmpty {
            VStack(alignment: .leading, spacing: Theme.space12) {
                HStack(spacing: Theme.space8) {
                    TrophyIcon(color: Theme.accent, size: Theme.type18)
                        .accessibilityHidden(true)
                    Text(.uiCompletionPersonalRecords)
                        .font(Theme.fontSans(Theme.typeCard, .bold))
                        .foregroundStyle(Theme.text)
                }

                VStack(spacing: Theme.space8) {
                    ForEach(records) { record in
                        Button {
                            onSelectExercise(record.exerciseName)
                        } label: {
                            HStack(spacing: Theme.space12) {
                                VStack(alignment: .leading, spacing: Theme.space2) {
                                    Text(CatalogLocalization.exercise(record.exerciseName, locale: locale))
                                        .font(Theme.fontSans(Theme.typeMeta, .semibold))
                                        .foregroundStyle(Theme.text)
                                        .multilineTextAlignment(.leading)

                                    Text(kindTitle(for: record.kind))
                                        .font(Theme.fontSans(Theme.type13))
                                        .foregroundStyle(Theme.text2)
                                }
                                Spacer(minLength: Theme.space8)
                                VStack(alignment: .trailing, spacing: Theme.space2) {
                                    Text(formattedValue(record.value, isWeighted: record.isWeighted))
                                        .font(Theme.fontMono(Theme.typeMeta, .bold))
                                        .foregroundStyle(Theme.accent)
                                    if let previous = record.previousValue {
                                        Text(formattedDelta(current: record.value, previous: previous, isWeighted: record.isWeighted))
                                            .font(Theme.fontMono(Theme.type12))
                                            .foregroundStyle(Theme.text2)
                                    }
                                }
                            }
                            .padding(Theme.space12)
                            .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
                            .background(Theme.surface2, in: .rect(cornerRadius: Theme.chipCornerRadius))
                        }
                        .buttonStyle(PressableButtonStyle(animates: false))
                    }
                }
            }
            .padding(Theme.cardInset)
            .background(Theme.accentDim, in: .rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .strokeBorder(Theme.accent.opacity(0.35), lineWidth: 1)
            }
            .accessibilityIdentifier("completion.records")
        }
    }

    private func kindTitle(for kind: WorkoutCompletionRecordKind) -> String {
        switch kind {
        case .maxWeight: locale.string(.uiCompletionRecordMaxWeight)
        case .maxSetReps: locale.string(.uiCompletionRecordBestSet)
        case .exerciseVolume: locale.string(.uiCompletionRecordBestVolume)
        }
    }

    private func formattedValue(_ value: Double, isWeighted: Bool) -> String {
        if isWeighted {
            return weightUnit.formatted(kilograms: value, locale: locale)
        }
        return locale.string(.uiRepsCount(Int(value.rounded())))
    }

    private func formattedDelta(current: Double, previous: Double, isWeighted: Bool) -> String {
        let diff = current - previous
        if isWeighted {
            let unitDiff = weightUnit.value(fromKilograms: diff)
                .formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(locale))
            return "+\(unitDiff) \(weightUnit.rawValue)"
        }
        return "+\(Int(diff.rounded()))"
    }
}
