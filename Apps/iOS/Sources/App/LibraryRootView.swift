import SwiftUI

struct LibraryRootView: View {
    @Environment(\.locale) private var locale
    let composition: AppComposition
    @Binding var path: [LibraryRoute]
    @State private var viewModel: LibraryViewModel

    init(composition: AppComposition, path: Binding<[LibraryRoute]>) {
        self.composition = composition
        _path = path
        _viewModel = State(initialValue: composition.library())
    }

    var body: some View {
        NavigationStack(path: $path) {
            LibraryView(viewModel: viewModel, showMovement: { path.append(.movement($0.id)) })
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: LibraryRoute.self) { route in
                    switch route {
                    case .movement(let id):
                        if let exercise = viewModel.exercise(id: id) {
                            MovementDetailView(
                                viewModel: composition.movement(exercise),
                                onHistory: { path.append(.exerciseHistory(exercise.name)) }
                            )
                        } else {
                            MonoLabel(text: locale.string(.uiMovementUnavailable), size: Theme.type10, color: Theme.text2)
                        }
                    case .exerciseHistory(let exerciseName):
                        ExerciseHistoryView(
                            viewModel: composition.exerciseHistory(exerciseName: exerciseName),
                            backLabel: .uiBackToLibrary
                        )
                    }
                }
        }
        .onChange(of: path) { _, value in
            if value.isEmpty { Task { await viewModel.load() } }
        }
    }
}
