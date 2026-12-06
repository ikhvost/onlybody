import SwiftUI

struct LogActivityView: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let viewModel: LogViewModel

    var body: some View {
        VStack(spacing: Theme.space20) {
            HStack(spacing: Theme.space8) {
                StatCard(
                    label: locale.string(.uiDesignStreak),
                    value: "\(viewModel.stats.current)",
                    isAccent: false
                )
                StatCard(
                    label: locale.string(.uiDesignBest),
                    value: "\(viewModel.stats.longest)",
                    isAccent: true
                )
                StatCard(
                    label: locale.string(.uiDesignSessions),
                    value: "\(viewModel.stats.total)",
                    isAccent: true
                )
            }

            VStack(alignment: .leading, spacing: Theme.space10) {
                MonoLabel(text: locale.string(.uiActivityLast20Weeks), size: Theme.typeMeta, color: Theme.text3, tracking: 1)

                VStack(spacing: Theme.space3) {
                    ForEach(0..<7, id: \.self) { row in
                        HStack(spacing: Theme.space3) {
                            ForEach(0..<20, id: \.self) { col in
                                let isActiveDay = viewModel.heatmap[row][col]
                                Group {
                                    if differentiateWithoutColor && !isActiveDay {
                                        RoundedRectangle(cornerRadius: Theme.activityCellCornerRadius)
                                            .strokeBorder(Theme.border2, lineWidth: Theme.dividerThickness)
                                    } else {
                                        Rectangle()
                                            .fill(isActiveDay ? Theme.accent : Theme.surface2)
                                            .clipShape(.rect(cornerRadius: Theme.activityCellCornerRadius))
                                    }
                                }
                                .frame(height: Theme.activityCellHeight)
                            }
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(.uiActivityDays(viewModel.activeDaysInHeatmap)))
                .padding(Theme.space10)
                .background(Theme.surface)
                .clipShape(.rect(cornerRadius: Theme.cornerRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.cornerRadius)
                        .stroke(Theme.border, lineWidth: 1)
                )
            }
        }
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.bottom, Theme.space24)
        .accessibilityIdentifier("log.activity")
    }
}
