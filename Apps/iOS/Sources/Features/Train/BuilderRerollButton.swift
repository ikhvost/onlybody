import SwiftUI

struct BuilderRerollButton: View {
    let viewModel: SessionBuilderViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space8) {
            Button {
                Task { await viewModel.reroll() }
            } label: {
                HStack(spacing: Theme.space8) {
                    if viewModel.isRerolling {
                        ProgressView().tint(Theme.accent)
                    } else {
                        RefreshIcon(color: Theme.accent, size: Theme.typeCard).accessibilityHidden(true)
                    }
                    Text(viewModel.isRerolling ? .smartRefreshingWorkout : .smartRefreshWorkout)
                }
                .font(Theme.fontSans(Theme.typeBody, .semibold))
                .foregroundStyle(Theme.text)
                .padding(.horizontal, Theme.cardInset)
                .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
                .overlay {
                    Capsule().strokeBorder(Theme.border2, lineWidth: Theme.dividerThickness)
                }
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(!viewModel.canReroll)
            .opacity(viewModel.canReroll || viewModel.isRerolling ? 1 : Theme.disabledControlOpacity)
            .accessibilityIdentifier("smart.reroll")
            if let message = viewModel.rerollMessage {
                Text(message).font(Theme.fontSans(Theme.typeMeta)).foregroundStyle(Theme.text2)
                    .accessibilityIdentifier("smart.reroll.message")
            }
        }.padding(.horizontal, Theme.horizontalPadding)
    }
}
