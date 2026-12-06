import SwiftUI

struct WorkoutTimingPicker: View {
    @Environment(\.locale) private var locale
    let title: String
    let unit: String
    let choices: [Int]
    @State var selection: Int
    let onSelect: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    init(title: String, unit: String, options: [Int], selection: Int, onSelect: @escaping (Int) -> Void) {
        self.title = title
        self.unit = unit
        self.choices = Array(Set(options + [selection])).sorted()
        _selection = State(initialValue: selection)
        self.onSelect = onSelect
    }

    var body: some View {
        VStack(spacing: Theme.space12) {
            HStack {
                Button(locale.string(.uiCancel)) { dismiss() }
                    .foregroundStyle(Theme.text2).frame(minWidth: Theme.touchSize, minHeight: Theme.touchSize)
                Spacer()
                Text(title).foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilitySortPriority(1)
                Spacer()
                Button(locale.string(.uiDone)) { onSelect(selection); dismiss() }
                    .foregroundStyle(Theme.accent).frame(minWidth: Theme.touchSize, minHeight: Theme.touchSize)
                    .accessibilityIdentifier("timing.done")
            }
            .font(Theme.fontSans(Theme.type15, .semibold))
            Picker(title, selection: $selection) {
                ForEach(choices, id: \.self) { value in
                    Text("\(value) \(unit)")
                        .font(Theme.fontMono(Theme.type20))
                        .tag(value)
                }
            }
            .pickerStyle(.wheel)
            .frame(height: Theme.timingWheelHeight)
            .accessibilityIdentifier("timing.wheel")
        }
        .padding(Theme.horizontalPadding)
        .presentationDetents([.height(Theme.timingPickerHeight)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.surface)
        .preferredColorScheme(.dark)
    }
}
