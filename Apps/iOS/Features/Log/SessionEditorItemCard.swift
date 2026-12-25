import SwiftUI

struct SessionEditorItemCard: View {
    @Environment(\.locale) private var locale
    let viewModel: SessionEditorViewModel
    let item: SessionEditorItemDraft
    var focusedField: FocusState<SessionEditorField?>.Binding
    var onReplace: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space12) {
            HStack(alignment: .center, spacing: Theme.space10) {
                Text(CatalogLocalization.exercise(item.exerciseName, locale: locale))
                    .font(Theme.fontSans(Theme.typeCard, .bold))
                    .foregroundStyle(Theme.text)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let onReplace {
                    ExerciseReplaceButton(identifier: "sessionEditor.replace.\(item.order)", onReplace: onReplace)
                }
            }

            if !item.sets.isEmpty {
                HStack(spacing: Theme.space10) {
                    Text("#")
                        .frame(width: Theme.touchSize)
                    Text(item.isTimed ? .uiSecondsShort : .uiReps)
                        .frame(maxWidth: .infinity)
                    if item.showsWeight {
                        Text(viewModel.weightUnitSymbol)
                            .frame(maxWidth: .infinity)
                    }
                    Spacer()
                        .frame(width: Theme.touchSize)
                }
                .font(Theme.fontMono(Theme.type12))
                .foregroundStyle(Theme.text3)

                ForEach(item.sets.enumerated(), id: \.element.id) { index, set in
                    SessionEditorSetRow(
                        viewModel: viewModel,
                        item: item,
                        set: set,
                        setIndex: index,
                        focusedField: focusedField
                    )
                }
            }

            HStack(spacing: Theme.space12) {
                Button {
                    focusedField.wrappedValue = nil
                    viewModel.addSet(to: item.id)
                } label: {
                    HStack(spacing: Theme.space6) {
                        PlusIcon(color: Theme.accent, size: Theme.type16)
                        Text(.uiAddSet)
                    }
                    .font(Theme.fontSans(Theme.typeMeta, .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: Theme.touchSize)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityIdentifier("sessionEditor.addSet.\(item.order)")

                if !item.showsWeight {
                    Spacer()
                    Button {
                        focusedField.wrappedValue = nil
                        viewModel.revealWeight(for: item.id)
                    } label: {
                        Text(.uiDesignAddWeight)
                            .font(Theme.fontSans(Theme.typeMeta, .semibold))
                            .foregroundStyle(Theme.text2)
                            .frame(minHeight: Theme.touchSize)
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityIdentifier("sessionEditor.addWeight.\(item.order)")
                }
            }
        }
        .padding(Theme.cardInset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .strokeBorder(Theme.border, lineWidth: Theme.dividerThickness)
        }
    }
}
