import SwiftUI

struct BuilderTiming: View {
    @Environment(\.locale) private var locale
    let viewModel: SessionBuilderViewModel
    @State private var selectedField: WorkoutTimingField?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space10) {
            HStack(spacing: Theme.space12) {
                if viewModel.mode == .smart && !viewModel.isDailySmart {
                    Button { selectedField = .duration } label: {
                        VStack(alignment: .leading, spacing: Theme.space6) {
                            MonoLabel(text: locale.string(.uiDuration), size: Theme.typeMeta, color: Theme.text2)
                            Text(.uiMinutesCount(viewModel.durationMinutes))
                                .font(Theme.fontMono(Theme.type18, .medium))
                                .foregroundStyle(Theme.accent)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Theme.space14)
                        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
                    }
                    .accessibilityLabel(Text(.uiWorkoutDuration(viewModel.durationMinutes)))
                    .accessibilityIdentifier("builder.duration")
                }
                Button { selectedField = .rest } label: {
                    VStack(alignment: .leading, spacing: Theme.space6) {
                        MonoLabel(text: locale.string(.uiSetRest), size: Theme.typeMeta, color: Theme.text2)
                        Text(viewModel.hasMixedRest ? locale.string(.uiMixed) : locale.string(.uiSecondsCount(viewModel.restSeconds)))
                            .font(Theme.fontMono(Theme.type18, .medium))
                            .foregroundStyle(Theme.accent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.space14)
                    .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
                }
                .accessibilityLabel(viewModel.hasMixedRest
                    ? locale.string(.uiSetRestVariesByExercise)
                    : locale.string(.uiSetRestSeconds(viewModel.restSeconds)))
                .accessibilityIdentifier("builder.rest")
            }
            .buttonStyle(PressableButtonStyle(animates: false))
            .disabled(viewModel.isSaving)
            if viewModel.mode == .smart && !viewModel.isDailySmart {
                Text(.uiSmartTimeBudgetHint)
                    .font(Theme.fontSans(Theme.typeMeta))
                    .foregroundStyle(Theme.text2)
            }
        }
        .padding(.horizontal, Theme.horizontalPadding)
        .padding(.top, Theme.space14)
        .sheet(item: $selectedField) { field in
            switch field {
            case .duration:
                WorkoutTimingPicker(title: locale.string(.uiDuration), unit: locale.string(.uiMin), options: WorkoutTimingOptions.durations,
                                    selection: viewModel.durationMinutes, onSelect: viewModel.setDurationMinutes)
            case .rest:
                WorkoutTimingPicker(title: locale.string(.uiSetRest), unit: locale.string(.uiSec), options: WorkoutTimingOptions.rests,
                                    selection: viewModel.restSeconds, onSelect: viewModel.setDefaultRestSeconds)
            }
        }
    }
}
