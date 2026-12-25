import SwiftUI

struct LogView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    let viewModel: LogViewModel
    let showSessionDetail: (UUID) -> Void

    private var contentState: String {
        if viewModel.isLoading { return "loading" }
        if viewModel.errorMessage != nil && viewModel.sessions.isEmpty { return "error" }
        return "content"
    }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            if viewModel.isLoading {
                ProgressView()
                    .tint(Theme.accent)
                    .transition(.opacity)
            } else if let errorMessage = viewModel.errorMessage, viewModel.sessions.isEmpty {
                VStack(spacing: Theme.space10) {
                    MonoLabel(text: errorMessage, size: Theme.typeMeta, color: Theme.text2, tracking: 0.4)
                    Button(locale.string(.uiRetry)) {
                        Task { await viewModel.load() }
                    }
                    .font(Theme.fontMono(Theme.typeMeta, .medium))
                    .foregroundStyle(Theme.accent)
                    .buttonStyle(PressableButtonStyle())
                }
                .transition(.opacity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.space0) {
                        LogHeader()
                        LogActivityView(viewModel: viewModel)

                        if viewModel.sessions.isEmpty {
                            LogEmpty()
                        } else {
                            LogList(viewModel: viewModel, showSessionDetail: showSessionDetail)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: contentState)
        .task { await viewModel.load() }
    }

}

#if DEBUG
#Preview("Log — empty") {
    LogView(
        viewModel: LogViewModel(
            sessions: PreviewSessionRepository()
        ),
        showSessionDetail: { _ in }
    )
    .preferredColorScheme(.dark)
}
#endif

#if DEBUG
#Preview("Log — filled") {
    LogView(
        viewModel: {
            var recent1 = SessionSnapshot()
            recent1.id = UUID()
            recent1.workoutName = "Upper Body"
            recent1.durationSeconds = 1450
            recent1.date = Calendar.current.date(byAdding: .day, value: -1, to: .now) ?? .now
            recent1.items = [
                SessionItemSnapshot(order: 0, exerciseName: "Standard Push-Ups", setReps: [12, 12, 10]),
                SessionItemSnapshot(order: 1, exerciseName: "Pull-Ups", setReps: [8, 8, 7]),
            ]

            var recent2 = SessionSnapshot()
            recent2.id = UUID()
            recent2.workoutName = "Lower Body"
            recent2.durationSeconds = 2178
            recent2.date = Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now
            recent2.items = [
                SessionItemSnapshot(order: 0, exerciseName: "Squats", setReps: [15, 15, 15]),
            ]

            var older = SessionSnapshot()
            older.id = UUID()
            older.workoutName = "Full Body"
            older.durationSeconds = 1800
            older.date = Calendar.current.date(byAdding: .day, value: -12, to: .now) ?? .now
            older.items = [
                SessionItemSnapshot(order: 0, exerciseName: "Standard Push-Ups", setReps: [12, 12, 12]),
                SessionItemSnapshot(order: 1, exerciseName: "Squats", setReps: [15, 15, 15]),
            ]

            let vm = LogViewModel(sessions: PreviewSessionRepository(sessions: [recent1, recent2, older]))
            Task { await vm.load() }
            return vm
        }(),
        showSessionDetail: { _ in }
    )
    .preferredColorScheme(.dark)
}
#endif
