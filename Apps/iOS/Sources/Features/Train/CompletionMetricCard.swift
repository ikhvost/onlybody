import SwiftUI

struct CompletionMetricCard: View {
    let label: String
    let value: String
    var detail: String?
    var progress: Double?
    var isAccent: Bool = false
    var valueIdentifier: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space6) {
            Text(label)
                .font(Theme.fontSans(Theme.type13))
                .foregroundStyle(Theme.text2)
                .lineLimit(1)

            HStack(alignment: .firstTextBaseline, spacing: Theme.space4) {
                Text(value)
                    .font(Theme.fontMono(Theme.type24, .medium))
                    .foregroundStyle(isAccent ? Theme.accent : Theme.text)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)

                if let detail {
                    Text(detail)
                        .font(Theme.fontMono(Theme.typeMeta))
                        .foregroundStyle(Theme.text3)
                        .lineLimit(1)
                }
            }

            if let progress {
                Capsule()
                    .fill(Theme.surface2)
                    .frame(height: Theme.completionProgressHeight)
                    .overlay {
                        Capsule()
                            .fill(Theme.accent)
                            .scaleEffect(x: min(max(progress, 0), 1), y: 1, anchor: .leading)
                    }
                    .clipShape(.capsule)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.space14)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.border, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(valueIdentifier ?? "")
    }
}
