import SwiftUI

struct SessionEditorSetRow: View {
    @Environment(\.locale) private var locale
    let viewModel: SessionEditorViewModel
    let item: SessionEditorItemDraft
    let set: SessionEditorSetDraft
    let setIndex: Int
    var focusedField: FocusState<SessionEditorField?>.Binding

    var body: some View {
        HStack(spacing: Theme.space10) {
            Text(setIndex + 1, format: .number)
                .font(Theme.fontMono(Theme.typeMeta))
                .foregroundStyle(Theme.text2)
                .frame(width: Theme.touchSize)

            let unitTitle = locale.string(item.isTimed ? .uiSecondsShort : .uiReps)
            NumericTextField(title: unitTitle, text: Binding(
                get: { set.repsText },
                set: { viewModel.updateReps($0, itemID: item.id, setID: set.id) }
            ))
            .frame(maxWidth: .infinity, minHeight: Theme.stepSize)
            .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.buttonRadius)
                    .stroke(viewModel.isRepsValid(set) ? Theme.border2 : Theme.danger)
            }
            .focused(focusedField, equals: .reps(set.id))
            .accessibilityLabel("\(unitTitle) \(setIndex + 1)")
            .accessibilityIdentifier("sessionEditor.reps.\(item.order).\(setIndex)")

            if item.showsWeight {
                NumericTextField(
                    title: viewModel.weightUnitSymbol,
                    text: Binding(
                        get: { set.weightText },
                        set: { viewModel.updateWeight($0, itemID: item.id, setID: set.id) }
                    ),
                    isDecimal: true,
                    numberLocale: viewModel.numberLocale
                )
                .frame(maxWidth: .infinity, minHeight: Theme.stepSize)
                .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.buttonRadius)
                        .stroke(viewModel.isWeightValid(set, showsWeight: item.showsWeight) ? Theme.border2 : Theme.danger)
                }
                .focused(focusedField, equals: .weight(set.id))
                .accessibilityLabel("\(viewModel.weightUnitSymbol) \(setIndex + 1)")
                .accessibilityIdentifier("sessionEditor.weight.\(item.order).\(setIndex)")
            }

            Button {
                focusedField.wrappedValue = nil
                viewModel.removeSet(set.id, from: item.id)
            } label: {
                TrashIcon(color: Theme.text3, size: Theme.type18)
                    .frame(width: Theme.touchSize, height: Theme.touchSize)
                    .contentShape(.rect)
            }
            .buttonStyle(PressableButtonStyle(animates: false))
            .accessibilityLabel(Text(.uiRemoveSetNumber(setIndex + 1)))
            .accessibilityIdentifier("sessionEditor.removeSet.\(item.order).\(setIndex)")
        }
        .font(Theme.fontMono(Theme.typeCard))
        .multilineTextAlignment(.center)
        .textFieldStyle(.plain)
    }
}
