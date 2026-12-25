import SwiftUI

struct WatchRootView: View {
    @Bindable var viewModel: WatchWorkoutViewModel

    var body: some View {
        Group {
            if let state = viewModel.state {
                TabView(selection: $viewModel.selectedPage) {
                    WatchControlsView(
                        locale: state.displayLocale,
                        showEndConfirmation: $viewModel.showEndConfirmation,
                        onConfirmEnd: { viewModel.confirmEndSession() }
                    )
                    .tag(0)

                    WatchActiveWorkoutView(
                        state: state,
                        heartRateBPM: viewModel.heartRateBPM,
                        activeEnergyKcal: viewModel.activeEnergyKcal,
                        crownField: $viewModel.crownField,
                        onStepReps: { viewModel.stepReps(increasing: $0) },
                        onStepWeight: { viewModel.stepWeight(increasing: $0) },
                        onCompleteSet: { viewModel.completeCurrentSet() },
                        onExtendRest: { viewModel.extendRest() },
                        onSkipRest: { viewModel.skipRest() },
                        onStartHold: { viewModel.startHold() },
                        onStopHold: { viewModel.stopHold() }
                    )
                    .tag(1)
                }
                .tabViewStyle(.page)
            } else {
                WatchIdleView(appName: viewModel.appName, locale: viewModel.displayLocale)
            }
        }
        .background(Color.black)
    }
}
