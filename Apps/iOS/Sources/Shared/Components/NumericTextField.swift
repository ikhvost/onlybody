import SwiftUI

/// Numeric text input that strips non-numeric characters on entry, including paste and dictation.
struct NumericTextField: View {
    let title: String
    @Binding var text: String
    var isDecimal = false
    var prompt: Text?
    var numberLocale: Locale = .current

    @State private var rawText: String
    private let parser = WorkoutNumberParser()

    init(
        title: String,
        text: Binding<String>,
        isDecimal: Bool = false,
        prompt: Text? = nil,
        numberLocale: Locale = .current
    ) {
        self.title = title
        self._text = text
        self.isDecimal = isDecimal
        self.prompt = prompt
        self.numberLocale = numberLocale
        self._rawText = State(initialValue: text.wrappedValue)
    }

    var body: some View {
        TextField(title, text: $rawText, prompt: prompt)
            .frame(maxWidth: .infinity, minHeight: Theme.stepSize)
            .keyboardType(isDecimal ? .decimalPad : .numberPad)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onChange(of: rawText) { _, newValue in
                let filtered = isDecimal
                    ? parser.filterDecimal(newValue, locale: numberLocale)
                    : parser.filterInteger(newValue)
                if filtered != newValue {
                    rawText = filtered
                }
                if text != filtered {
                    text = filtered
                }
            }
            .onChange(of: text) { _, newValue in
                if rawText != newValue {
                    rawText = newValue
                }
            }
    }
}
