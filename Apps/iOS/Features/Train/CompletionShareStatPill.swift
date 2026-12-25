import SwiftUI

struct CompletionShareStatPill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text(label)
                .font(Theme.fontSans(Theme.type11))
                .foregroundStyle(Theme.text3)
                .lineLimit(1)
            Text(value)
                .font(Theme.fontMono(Theme.type14, .semibold))
                .foregroundStyle(Theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.space10)
        .padding(.vertical, Theme.space8)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.chipCornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.chipCornerRadius)
                .strokeBorder(Theme.border, lineWidth: 1)
        }
    }
}
