import SwiftUI

struct ActiveWorkoutCompletionView: View {
    @Environment(\.locale) private var locale
    let elapsedString: String
    let completedSets: Int
    let saveState: SessionSaveState
    let onRetry: () -> Void
    let errorMessage: String?
    let onEnd: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.sectionGap) {
                Text(.uiSessionComplete).font(Theme.fontSans(Theme.typeHeading, .bold))
                Text(elapsedString).font(Theme.fontMono(Theme.typeTimer)).foregroundStyle(Theme.accent)
                Text(.uiDesignCompletedSets).font(Theme.fontSans(Theme.typeBody))
                Text(completedSets, format: .number).font(Theme.fontMono(Theme.typeNumber))
                    .accessibilityIdentifier("completion.sets")
                Text(status).font(Theme.fontSans(Theme.typeBody)).foregroundStyle(saveState == .failed ? Theme.danger : Theme.text2)
                    .accessibilityIdentifier("completion.status")
            }.padding(Theme.horizontalPadding)
        }.scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Theme.space12) {
                if saveState == .failed {
                    PrimaryButton(title: locale.string(.uiRetrySave), action: onRetry)
                        .accessibilityIdentifier("completion.retry")
                } else {
                    PrimaryButton(title: locale.string(.uiClose), action: onEnd,
                                  disabled: saveState != .saved && saveState != .noCompletedSets)
                        .accessibilityIdentifier("active.close")
                }
            }.padding(Theme.cardInset).background(Theme.bg)
        }
        .foregroundStyle(Theme.text).background(Theme.bg)
    }

    private var status: String {
        switch saveState {
        case .saved: locale.string(.uiDesignSaved)
        case .failed: errorMessage ?? locale.string(.uiCouldNotSaveSession)
        case .noCompletedSets: locale.string(.uiDesignNoSets)
        case .idle, .saving: locale.string(.uiDesignSaving)
        }
    }
}
