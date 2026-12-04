import SwiftUI

struct CompletionActivityPanel: View {
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let summary: WorkoutCompletionSummary
    let saveState: SessionSaveState
    @Binding var selectedDate: Date?
    @State private var revealToday = false

    var body: some View {
        let heatmap = summary.activityHeatmap
        let activeDay = resolvedSelectedDay(in: heatmap)

        VStack(alignment: .leading, spacing: Theme.space14) {
            HStack(spacing: Theme.space8) {
                MonoLabel(
                    text: locale.string(.uiCompletionLast12Weeks),
                    size: Theme.type13,
                    color: Theme.text3,
                    tracking: 1.0
                )
                Spacer()
                if summary.isNewLongestStreak {
                    HStack(spacing: Theme.space4) {
                        TrophyIcon(color: Theme.accent, size: Theme.type14)
                            .accessibilityHidden(true)
                        Text(.uiCompletionNewBestStreak)
                            .font(Theme.fontSans(Theme.type12, .semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    .padding(.horizontal, Theme.space10)
                    .padding(.vertical, Theme.space4)
                    .background(Theme.accentDim, in: .capsule)
                }
            }

            VStack(spacing: Theme.space4) {
                ForEach(0..<heatmap.rows.count, id: \.self) { row in
                    HStack(spacing: Theme.space4) {
                        ForEach(0..<heatmap.rows[row].count, id: \.self) { col in
                            let day = heatmap.rows[row][col]
                            let isSelected = activeDay.map { Calendar.current.isDate($0.date, inSameDayAs: day.date) } ?? false
                            Button {
                                if !day.isFuture { selectedDate = day.date }
                            } label: {
                                RoundedRectangle(cornerRadius: Theme.completionHeatmapCellCornerRadius)
                                    .fill(cellColor(for: day))
                                    .frame(height: Theme.completionHeatmapCellHeight)
                                    .overlay {
                                        if isSelected && !day.isFuture {
                                            RoundedRectangle(cornerRadius: Theme.completionHeatmapCellCornerRadius)
                                                .stroke(Theme.text, lineWidth: 1.5)
                                        }
                                    }
                                    .scaleEffect(day.isToday && revealToday && !reduceMotion ? 1.08 : 1.0)
                                    .shadow(
                                        color: day.isToday && revealToday ? Theme.accent.opacity(0.45) : .clear,
                                        radius: Theme.completionTodayGlowRadius
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(day.isFuture)
                            .accessibilityLabel(dayAccessibilityLabel(day))
                        }
                    }
                }
            }
            .accessibilityIdentifier("completion.activity.heatmap")

            if let activeDay {
                VStack(alignment: .leading, spacing: Theme.space4) {
                    Text(activeDay.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().locale(locale)))
                        .font(Theme.fontMono(Theme.type12))
                        .foregroundStyle(Theme.text3)

                    if activeDay.isActive {
                        let names = activeDay.workoutNames.isEmpty
                            ? locale.string(.uiMySession)
                            : activeDay.workoutNames.joined(separator: " · ")
                        let duration = Duration.seconds(activeDay.totalDurationSeconds)
                            .formatted(.time(pattern: .minuteSecond))
                        HStack(spacing: Theme.space8) {
                            Text(names)
                                .font(Theme.fontSans(Theme.typeMeta, .semibold))
                                .foregroundStyle(Theme.text)
                            Spacer(minLength: Theme.space8)
                            Text(duration)
                                .font(Theme.fontMono(Theme.typeMeta))
                                .foregroundStyle(Theme.accent)
                        }
                    } else {
                        Text(.uiCompletionNoWorkoutsOnDay)
                            .font(Theme.fontSans(Theme.typeMeta))
                            .foregroundStyle(Theme.text2)
                    }
                }
                .padding(Theme.space12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface2, in: .rect(cornerRadius: Theme.chipCornerRadius))
                .accessibilityIdentifier("completion.activity.dayDetail")
            }

            HStack(spacing: Theme.space8) {
                StatCard(
                    label: locale.string(.uiDesignStreak),
                    value: "\(summary.streakStats.current)",
                    isAccent: summary.streakStats.current > 0
                )
                StatCard(
                    label: locale.string(.uiDesignBest),
                    value: "\(summary.streakStats.longest)",
                    isAccent: true
                )
                StatCard(
                    label: locale.string(.uiDesignSessions),
                    value: "\(summary.streakStats.total)",
                    isAccent: true
                )
            }
        }
        .onAppear {
            triggerRevealIfNeeded()
        }
        .onChange(of: saveState) { _, _ in
            triggerRevealIfNeeded()
        }
    }

    private func triggerRevealIfNeeded() {
        guard saveState == .saved || saveState == .idle else { return }
        if reduceMotion {
            revealToday = true
        } else {
            withAnimation(.spring(duration: 0.45, bounce: 0.35)) {
                revealToday = true
            }
        }
    }

    private func cellColor(for day: ActivityHeatmapDay) -> Color {
        if day.isFuture {
            return Theme.surface2.opacity(0.35)
        }
        if day.isActive {
            return Theme.accent
        }
        return Theme.surface2
    }

    private func resolvedSelectedDay(in heatmap: ActivityHeatmap) -> ActivityHeatmapDay? {
        if let selectedDate {
            for row in heatmap.rows {
                if let match = row.first(where: { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }) {
                    return match
                }
            }
        }
        return heatmap.todayDay
    }

    private func dayAccessibilityLabel(_ day: ActivityHeatmapDay) -> String {
        let dateText = day.date.formatted(.dateTime.month(.abbreviated).day().locale(locale))
        if day.isActive {
            let names = day.workoutNames.joined(separator: ", ")
            return names.isEmpty ? dateText : "\(dateText): \(names)"
        }
        return "\(dateText): \(locale.string(.uiCompletionNoWorkoutsOnDay))"
    }
}
