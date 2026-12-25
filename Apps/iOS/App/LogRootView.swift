import SwiftUI

struct LogRootView: View {
    @Environment(\.locale) private var locale
    @State var viewModel: LogViewModel
    @Binding var path: [LogRoute]
    let revision: Int
    let makeDetail: (SessionSnapshot) -> SessionDetailViewModel
    let makeEditor: (SessionSnapshot) -> SessionEditorViewModel
    let makeMovement: (ExerciseSnapshot) -> MovementDetailViewModel
    let makeExerciseHistory: (String) -> ExerciseHistoryViewModel

    var body: some View {
        NavigationStack(path: $path) {
            LogView(viewModel: viewModel, showSessionDetail: { path.append(.session($0)) })
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: LogRoute.self) { route in
                    switch route {
                    case .session(let id):
                        if let session = viewModel.sessions.first(where: { $0.id == id }) {
                            SessionDetailView(
                                viewModel: makeDetail(session),
                                makeEditor: makeEditor,
                                makeMovement: makeMovement,
                                onExerciseHistory: { path.append(.exerciseHistory($0)) },
                                onSessionUpdated: { _ in Task { await viewModel.load() } },
                                onSessionDeleted: { path.removeAll() }
                            )
                        } else {
                            MonoLabel(text: locale.string(.uiSessionUnavailable), size: Theme.type10, color: Theme.text2)
                        }
                    case .exerciseHistory(let exerciseName):
                        ExerciseHistoryView(
                            viewModel: makeExerciseHistory(exerciseName),
                            backLabel: .uiBackToLog
                        )
                    }
                }
        }
        .task(id: revision) { await viewModel.load() }
        .onChange(of: path) { _, value in
            if value.isEmpty { Task { await viewModel.load() } }
        }
    }
}
