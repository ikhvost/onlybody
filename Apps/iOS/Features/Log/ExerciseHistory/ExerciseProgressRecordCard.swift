import SwiftUI

struct ExerciseProgressRecordCard: View {
    let label: String
    let value: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space6) {
            Text(label)
                .font(Theme.fontSans(Theme.type13))
                .foregroundStyle(Theme.text2)
                .lineLimit(1)

            HStack(alignment: .firstTextBaseline, spacing: Theme.space4) {
                Text(value)
                    .font(Theme.fontMono(Theme.type24, .medium))
                    .foregroundStyle(Theme.accent)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)

                if let detail {
                    Text(detail)
                        .font(Theme.fontMono(Theme.typeMeta))
                        .foregroundStyle(Theme.text3)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.space14)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.border, lineWidth: Theme.dividerThickness)
        }
        .accessibilityElement(children: .combine)
    }
}
