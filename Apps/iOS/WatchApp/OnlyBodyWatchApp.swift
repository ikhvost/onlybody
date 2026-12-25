import SwiftUI

@main
struct OnlyBodyWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var appDelegate
    @State private var viewModel: WatchWorkoutViewModel

    init() {
        let model = WatchWorkoutViewModel(
            configuration: .current,
            healthSession: SystemWatchHealthSession(),
            connectivity: SystemWatchConnectivityBridge(),
            haptics: SystemWatchHaptics()
        )
        _viewModel = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup {
            WatchRootView(viewModel: viewModel)
                .environment(\.locale, viewModel.displayLocale)
                .onAppear {
                    appDelegate.onWorkoutConfiguration = { [viewModel] configuration in
                        viewModel.handleWorkoutConfiguration(configuration)
                    }
                }
        }
    }
}
