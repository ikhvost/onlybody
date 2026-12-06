import SwiftUI

struct WorkoutRow: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let workout: WorkoutSnapshot
    let isToday: Bool
    let onEditTap: () -> Void
    let onStartTap: () -> Void
    var onOverviewTap: () -> Void = {}

    var body: some View {
        VStack(spacing: Theme.space16) {
            Button(action: onOverviewTap) {
                HStack(spacing: Theme.space12) {
                    VStack(alignment: .leading, spacing: Theme.space8) {
                        if isToday && differentiateWithoutColor {
                            MonoLabel(text: locale.string(.uiToday), size: Theme.type12, color: Theme.accent, tracking: 0.6)
                        }
                        if workout.mode == WorkoutMode.smart.rawValue {
                            Text(.smartSmart).font(Theme.fontMono(Theme.typeMeta, .semibold)).foregroundStyle(Theme.accent)
                        }
                        Text(workout.name).font(Theme.fontSans(Theme.typeCard, .bold)).foregroundStyle(Theme.text)
                        if let settings = workout.smartSettings {
                            Text(.uiMinutesCount(settings.configuration.durationMinutes))
                                .font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                        } else {
                            let days = workout.scheduledDays.map { CatalogLocalization.label($0, locale: locale) }
                            let schedule = days.isEmpty ? locale.string(.uiUnscheduled) : days.joined(separator: " · ")
                            Text(.uiWorkoutSummary(schedule, workout.items.count))
                                .font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                        }
                    }
                    Spacer(minLength: Theme.space0)
                    ChevronIcon(color: Theme.text2)
                }.frame(minHeight: Theme.touchSize).contentShape(.rect)
            }
            .buttonStyle(PressableButtonStyle(animates: false)).accessibilityIdentifier("workout.overview.\(workout.name)")
            HStack(spacing: Theme.space12) {
                GhostButton(title: locale.string(.uiDesignEdit), action: onEditTap)
                    .accessibilityLabel(Text(.uiEditWorkout(workout.name)))
                    .accessibilityInputLabels([locale.string(.uiDesignEdit), locale.string(.uiEditWorkout(workout.name))])
                    .accessibilityIdentifier("workout.edit.\(workout.name)")
                PrimaryButton(title: locale.string(.uiDesignStart), action: onStartTap,
                              disabled: workout.items.isEmpty && workout.mode != WorkoutMode.smart.rawValue)
                    .accessibilityLabel(Text(.uiStartWorkout(workout.name)))
                    .accessibilityInputLabels([locale.string(.uiDesignStart), locale.string(.uiStartWorkout(workout.name))])
                    .accessibilityIdentifier("workout.start.\(workout.name)")
            }
        }
        .padding(Theme.cardInset).background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(isToday ? Theme.accent : Theme.border2,
                        lineWidth: isToday && differentiateWithoutColor ? Theme.space2 : Theme.dividerThickness)
        }
    }
}
