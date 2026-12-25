import SwiftUI

struct WatchSetView: View {
    let state: WatchWorkoutState
    @Binding var crownField: WatchCrownField
    let isLuminanceReduced: Bool
    let onStepReps: (Bool) -> Void
    let onStepWeight: (Bool) -> Void
    let onCompleteSet: () -> Void

    @State private var crownValue: Double = 0
    @FocusState private var isCrownFocused: Bool

    var body: some View {
        VStack(spacing: Theme.space6) {
            VStack(spacing: Theme.space2) {
                Text(state.exerciseName)
                    .font(Theme.fontSans(Theme.type14, .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if state.totalSets > 0 {
                    Text(state.displayLocale.string(.uiWatchSetCounter(state.setNumber, state.totalSets)))
                        .font(Theme.fontMono(Theme.type11))
                        .foregroundStyle(Theme.accent)
                }
            }

            Spacer(minLength: Theme.space2)

            HStack(spacing: Theme.space6) {
                Button {
                    crownField = .reps
                    isCrownFocused = true
                    onStepReps(false)
                } label: {
                    Text("−")
                        .font(Theme.fontMono(Theme.type18, .semibold))
                        .frame(width: Theme.space28, height: Theme.space28)
                        .background(Theme.surface)
                        .clipShape(.circle)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.text)
                .disabled(isLuminanceReduced)

                Button {
                    crownField = .reps
                    isCrownFocused = true
                } label: {
                    VStack(spacing: Theme.space0) {
                        Text(state.reps, format: .number)
                            .font(Theme.fontMono(Theme.type20, .bold))
                            .foregroundStyle(crownField == .reps ? Theme.accent : Theme.text)
                        Text(state.displayLocale.string(.uiReps))
                            .font(Theme.fontSans(Theme.type9))
                            .foregroundStyle(Theme.text3)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)

                Button {
                    crownField = .reps
                    isCrownFocused = true
                    onStepReps(true)
                } label: {
                    Text("+")
                        .font(Theme.fontMono(Theme.type18, .semibold))
                        .frame(width: Theme.space28, height: Theme.space28)
                        .background(Theme.surface)
                        .clipShape(.circle)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.text)
                .disabled(isLuminanceReduced)
            }

            if state.showsWeight {
                HStack(spacing: Theme.space6) {
                    Button {
                        crownField = .weight
                        isCrownFocused = true
                        onStepWeight(false)
                    } label: {
                        Text("−")
                            .font(Theme.fontMono(Theme.type16, .semibold))
                            .frame(width: Theme.space28, height: Theme.space28)
                            .background(Theme.surface)
                            .clipShape(.circle)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.text)
                    .disabled(isLuminanceReduced)

                    Button {
                        crownField = .weight
                        isCrownFocused = true
                    } label: {
                        VStack(spacing: Theme.space0) {
                            Text(formattedWeight)
                                .font(Theme.fontMono(Theme.type16, .semibold))
                                .foregroundStyle(crownField == .weight ? Theme.accent : Theme.text)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(state.displayLocale.string(.uiWatchWeight))
                                .font(Theme.fontSans(Theme.type9))
                                .foregroundStyle(Theme.text3)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)

                    Button {
                        crownField = .weight
                        isCrownFocused = true
                        onStepWeight(true)
                    } label: {
                        Text("+")
                            .font(Theme.fontMono(Theme.type16, .semibold))
                            .frame(width: Theme.space28, height: Theme.space28)
                            .background(Theme.surface)
                            .clipShape(.circle)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.text)
                    .disabled(isLuminanceReduced)
                }
            }

            Spacer(minLength: Theme.space2)

            Button(action: onCompleteSet) {
                Text(state.displayLocale.string(.uiDone))
                    .font(Theme.fontSans(Theme.type15, .semibold))
                    .foregroundStyle(Theme.accentDark)
                    .frame(maxWidth: .infinity)
                    .frame(height: Theme.space36)
                    .background(Theme.accent)
                    .clipShape(.capsule)
            }
            .buttonStyle(.plain)
            .disabled(isLuminanceReduced)
        }
        .focusable(true)
        .focused($isCrownFocused)
        .digitalCrownRotation(
            $crownValue,
            from: -10_000,
            through: 10_000,
            by: 1,
            sensitivity: .low,
            isContinuous: true,
            isHapticFeedbackEnabled: false
        )
        .onChange(of: crownValue) { oldValue, newValue in
            let delta = Int((newValue - oldValue).rounded())
            guard delta != 0 else { return }
            let increasing = delta > 0
            if crownField == .weight && state.showsWeight {
                onStepWeight(increasing)
            } else {
                onStepReps(increasing)
            }
        }
        .onAppear {
            isCrownFocused = true
        }
    }

    private var formattedWeight: String {
        state.weightUnit.formatted(kilograms: state.weightKg, locale: state.displayLocale)
    }
}
