import SwiftUI

struct ActiveWorkoutHoldTimerView: View {
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    let onDismissKeyboard: () -> Void

    var body: some View {
        if viewModel.isCurrentExerciseTimed && viewModel.hasStarted && (viewModel.isHoldTimerActive || viewModel.canStartHoldTimer) {
            VStack(alignment: .leading, spacing: Theme.space12) {
                switch viewModel.holdTimer.phase {
                case .idle:
                    idleContent
                case .preparing(let remaining):
                    preparingContent(remaining: remaining)
                case .holding(let elapsed):
                    holdingContent(elapsed: elapsed)
                }
            }
            .padding(Theme.cardInset)
            .background(cardBackground, in: .rect(cornerRadius: Theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .strokeBorder(cardBorder, lineWidth: Theme.dividerThickness)
            }
            .accessibilityIdentifier("active.hold.card")
        }
    }

    private var cardBackground: Color {
        viewModel.isHoldTimerActive ? Theme.accentDim : Theme.surface
    }

    private var cardBorder: Color {
        if viewModel.holdTimer.isHolding && viewModel.holdTimer.hasReachedTarget {
            return Theme.accent
        }
        return viewModel.isHoldTimerActive ? Theme.accent.opacity(0.35) : Theme.border
    }

    private var idleContent: some View {
        VStack(alignment: .leading, spacing: Theme.space12) {
            HStack(spacing: Theme.space12) {
                VStack(alignment: .leading, spacing: Theme.space2) {
                    Text(.uiHoldTimer)
                        .font(Theme.fontSans(Theme.typeMeta, .semibold))
                        .foregroundStyle(Theme.text)
                    if let setNumber = viewModel.holdTimerSetNumber {
                        Text(.uiSetNumber(setNumber))
                            .font(Theme.fontMono(Theme.type13))
                            .foregroundStyle(Theme.text2)
                    }
                }

                Spacer(minLength: Theme.space8)

                Button {
                    onDismissKeyboard()
                    viewModel.startHoldTimer()
                } label: {
                    HStack(spacing: Theme.space6) {
                        PlayIcon(color: Theme.accentDark, size: Theme.type14)
                            .accessibilityHidden(true)
                        Text(.uiHoldStart)
                            .font(Theme.fontSans(Theme.typeMeta, .bold))
                    }
                    .foregroundStyle(Theme.accentDark)
                    .padding(.horizontal, Theme.space16)
                    .frame(minWidth: Theme.touchSize, minHeight: Theme.touchSize)
                    .background(Theme.accent, in: .capsule)
                }
                .buttonStyle(PressableButtonStyle(animates: false))
                .disabled(!viewModel.canStartHoldTimer)
                .accessibilityIdentifier("active.hold.start")
            }

            HStack(spacing: Theme.space10) {
                Button {
                    onDismissKeyboard()
                    viewModel.stepHoldTarget(increasing: false)
                } label: {
                    Text("−")
                        .font(Theme.fontSans(Theme.typeCard))
                        .foregroundStyle(Theme.text)
                        .frame(width: Theme.touchSize, height: Theme.touchSize)
                        .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .opacity(viewModel.canDecreaseHoldTarget ? 1 : Theme.disabledControlOpacity)
                .disabled(!viewModel.canDecreaseHoldTarget)
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityLabel(Text(.uiDecrease(locale.string(.uiHoldTimer))))
                .accessibilityIdentifier("active.hold.target.decrease")

                Group {
                    if viewModel.holdTimerTargetSeconds > 0 {
                        Text(.uiSecondsCount(viewModel.holdTimerTargetSeconds))
                            .font(Theme.fontMono(Theme.typeCard, .semibold))
                            .foregroundStyle(Theme.text)
                    } else {
                        Text(.uiMaxHold)
                            .font(Theme.fontSans(Theme.typeMeta, .medium))
                            .foregroundStyle(Theme.text2)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: Theme.touchSize)
                .accessibilityIdentifier("active.hold.target.value")

                Button {
                    onDismissKeyboard()
                    viewModel.stepHoldTarget(increasing: true)
                } label: {
                    Text("+")
                        .font(Theme.fontSans(Theme.typeCard))
                        .foregroundStyle(Theme.text)
                        .frame(width: Theme.touchSize, height: Theme.touchSize)
                        .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .opacity(viewModel.canIncreaseHoldTarget ? 1 : Theme.disabledControlOpacity)
                .disabled(!viewModel.canIncreaseHoldTarget)
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityLabel(Text(.uiIncrease(locale.string(.uiHoldTimer))))
                .accessibilityIdentifier("active.hold.target.increase")
            }
        }
    }

    private func preparingContent(remaining: Int) -> some View {
        Text(remaining, format: .number)
            .font(Theme.fontMono(Theme.typeNumber, .bold))
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, minHeight: Theme.touchSize)
            .accessibilityLabel("\(locale.string(.uiHoldGetReady)) \(remaining)")
            .accessibilityIdentifier("active.hold.countdown")
    }

    private func holdingContent(elapsed: Int) -> some View {
        VStack(alignment: .leading, spacing: Theme.space14) {
            HStack(alignment: .center, spacing: Theme.space12) {
                VStack(alignment: .leading, spacing: Theme.space4) {
                    HStack(spacing: Theme.space6) {
                        if viewModel.holdTimer.hasReachedTarget {
                            CheckIcon(color: Theme.accent, size: Theme.type14)
                                .accessibilityHidden(true)
                            Text(.uiHoldTargetReached)
                                .font(Theme.fontSans(Theme.typeMeta, .semibold))
                                .foregroundStyle(Theme.accent)
                        } else {
                            Text(.uiHoldActive)
                                .font(Theme.fontSans(Theme.typeMeta, .semibold))
                                .foregroundStyle(Theme.text2)
                        }
                    }

                    if viewModel.holdTimer.targetSeconds > 0 {
                        Text(.uiTargetSeconds(viewModel.holdTimer.targetSeconds))
                            .font(Theme.fontMono(Theme.type13))
                            .foregroundStyle(Theme.text2)
                    }
                }

                Spacer(minLength: Theme.space8)

                Text(Duration.seconds(elapsed), format: .time(pattern: .minuteSecond(padMinuteToLength: 2)))
                    .font(Theme.fontMono(Theme.type38, .bold))
                    .foregroundStyle(viewModel.holdTimer.hasReachedTarget ? Theme.accent : Theme.text)
                    .accessibilityIdentifier("active.hold.elapsed")
            }

            HStack(spacing: Theme.space10) {
                Button {
                    viewModel.cancelHoldTimer()
                } label: {
                    Text(.uiCancel)
                        .font(Theme.fontSans(Theme.typeMeta, .semibold))
                        .foregroundStyle(Theme.text)
                        .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
                        .background(Theme.surface2, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityIdentifier("active.hold.cancel")

                Button {
                    onDismissKeyboard()
                    viewModel.stopHoldTimer()
                } label: {
                    HStack(spacing: Theme.space8) {
                        StopIcon(color: Theme.accentDark, size: Theme.type15)
                            .accessibilityHidden(true)
                        Text(.uiHoldStop)
                            .font(Theme.fontSans(Theme.typeMeta, .bold))
                    }
                    .foregroundStyle(Theme.accentDark)
                    .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
                    .background(Theme.accent, in: .rect(cornerRadius: Theme.buttonRadius))
                }
                .buttonStyle(PressableButtonStyle(animates: false))
                .accessibilityIdentifier("active.hold.stop")
            }
        }
    }

}
