import SwiftUI

struct BuilderMovementNumber: View {
    @Environment(\.locale) private var locale
    let viewModel: SessionBuilderViewModel
    let movement: MovementConfig
    let field: String

    var body: some View {
        WorkoutNumberInput(title: title, identifier: field,
                           text: Binding(get: { viewModel.numberText(field, movement: movement) },
                                         set: { viewModel.enterNumber($0, field: field, id: movement.id) }),
                           hasError: viewModel.numberHasError(field, id: movement.id),
                           canDecrease: canDecrease,
                           onDecrease: { viewModel.stepNumber(field, id: movement.id, increasing: false) },
                           onIncrease: { viewModel.stepNumber(field, id: movement.id, increasing: true) },
                           onEditingChanged: { focused in
                               guard field == "Reps" else { return }
                               if focused { viewModel.beginRepsEditing(movement.id) } else { viewModel.endRepsEditing(movement.id) }
                           })
    }

    private var canDecrease: Bool {
        switch field {
        case "Sets": movement.sets > 1
        case "Reps": movement.reps > 1
        default: movement.restSeconds > viewModel.minimumRest
        }
    }

    private var title: String {
        switch field {
        case "Sets": locale.string(.uiSets)
        case "Reps": locale.string(movement.isTimed ? .uiSeconds : .uiReps)
        default: locale.string(.uiRest)
        }
    }
}
