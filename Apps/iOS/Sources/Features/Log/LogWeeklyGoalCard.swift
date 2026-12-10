import SwiftUI

struct LogWeeklyGoalCard: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let completed: Int
    let goal: Int
    let options: [Int]
    @Binding var selectedGoal: Int

    var body: some View {
        let segmentCount = max(1, goal)
        Menu {
            Picker(locale.string(.uiWeeklyGoal), selection: $selectedGoal) {
                ForEach(options, id: \.self) { days in
                    Text(locale.string(.uiWeeklyGoalOption(days))).tag(days)
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: Theme.space10) {
                HStack(spacing: Theme.space8) {
                    Text(.uiThisWeek)
                        .font(Theme.fontSans(Theme.typeMeta, .medium))
                        .foregroundStyle(Theme.text2)
                    Spacer()
                    Text("\(completed)/\(goal)")
                        .font(Theme.fontMono(Theme.typeMeta, .medium))
                        .foregroundStyle(completed >= goal ? Theme.accent : Theme.text)
                    ChevronIcon(color: Theme.text3, size: Theme.type14)
                        .rotationEffect(.degrees(90))
                }

                HStack(spacing: Theme.space4) {
                    ForEach(0..<segmentCount, id: \.self) { index in
                        if index < completed {
                            Capsule()
                                .fill(Theme.accent)
                                .frame(height: Theme.space6)
                        } else if differentiateWithoutColor {
                            Capsule()
                                .strokeBorder(Theme.border2, lineWidth: Theme.dividerThickness)
                                .frame(height: Theme.space6)
                        } else {
                            Capsule()
                                .fill(Theme.surface2)
                                .frame(height: Theme.space6)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: Theme.space44, alignment: .leading)
            .padding(Theme.space14)
            .background(Theme.surface)
            .clipShape(.rect(cornerRadius: Theme.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(Theme.border, lineWidth: 1)
            )
            .contentShape(.rect)
        }
        .accessibilityLabel(locale.string(.uiThisWeek))
        .accessibilityValue(locale.string(.uiWeeklyGoalProgressAccessibility(completed, goal)))
        .accessibilityIdentifier("log.weeklyGoal")
    }
}
