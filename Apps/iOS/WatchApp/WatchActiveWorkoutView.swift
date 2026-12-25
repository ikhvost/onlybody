import SwiftUI

struct WatchActiveWorkoutView: View {
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    let state: WatchWorkoutState
    let heartRateBPM: Double?
    let activeEnergyKcal: Double?
    @Binding var crownField: WatchCrownField
    let onStepReps: (Bool) -> Void
    let onStepWeight: (Bool) -> Void
    let onCompleteSet: () -> Void
    let onExtendRest: () -> Void
    let onSkipRest: () -> Void
    let onStartHold: () -> Void
    let onStopHold: () -> Void

    private var isRestActive: Bool {
        guard let deadline = state.restDeadline else { return false }
        return deadline > Date.now
    }

    var body: some View {
        VStack(spacing: Theme.space6) {
            WatchTelemetryHeaderView(
                startedAt: state.startedAt,
                heartRateBPM: heartRateBPM,
                activeEnergyKcal: activeEnergyKcal,
                locale: state.displayLocale
            )

            if state.allSetsCompleted {
                VStack(spacing: Theme.space8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(Theme.fontSans(Theme.type28))
                        .foregroundStyle(Theme.accent)
                    Text(state.displayLocale.string(.uiAllSetsCompleted))
                        .font(Theme.fontSans(Theme.type15, .semibold))
                        .foregroundStyle(Theme.text)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isRestActive, let deadline = state.restDeadline {
                WatchRestView(
                    deadline: deadline,
                    exerciseName: state.exerciseName,
                    setNumber: state.setNumber,
                    totalSets: state.totalSets,
                    locale: state.displayLocale,
                    isLuminanceReduced: isLuminanceReduced,
                    onExtendRest: onExtendRest,
                    onSkipRest: onSkipRest
                )
            } else if state.isTimed {
                WatchHoldView(
                    state: state,
                    isLuminanceReduced: isLuminanceReduced,
                    onStartHold: onStartHold,
                    onStopHold: onStopHold
                )
            } else {
                WatchSetView(
                    state: state,
                    crownField: $crownField,
                    isLuminanceReduced: isLuminanceReduced,
                    onStepReps: onStepReps,
                    onStepWeight: onStepWeight,
                    onCompleteSet: onCompleteSet
                )
            }
        }
        .padding(.horizontal, Theme.space10)
        .padding(.top, Theme.space2)
        .padding(.bottom, Theme.space14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}
