import SwiftUI

/// Read-only presentation of the live session plan; opening it never pauses workout timers.
struct ActiveWorkoutMusclesSheet: View {
    @Environment(\.locale) private var locale
    let viewModel: ActiveWorkoutViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: Theme.space0) {
            NavBarView {} trailing: {
                Button(locale.string(.uiClose)) { dismiss() }
                    .font(Theme.fontSans(Theme.typeMeta, .semibold))
                    .frame(minWidth: Theme.touchSize, minHeight: Theme.touchSize)
                    .accessibilityIdentifier("active.muscles.close")
            }
            ScrollView {
                WorkoutMuscleSummaryView(summary: viewModel.muscleSummary, identifier: "active.muscles.summary")
                    .padding(Theme.horizontalPadding)
            }.scrollIndicators(.hidden)
        }
        .foregroundStyle(Theme.text).tint(Theme.accent)
        .background(Theme.bg.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
    }
}
