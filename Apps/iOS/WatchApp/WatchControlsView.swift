import SwiftUI

struct WatchControlsView: View {
    let locale: Locale
    @Binding var showEndConfirmation: Bool
    let onConfirmEnd: () -> Void

    var body: some View {
        VStack(spacing: Theme.space12) {
            Spacer()

            Button {
                showEndConfirmation = true
            } label: {
                Text(locale.string(.uiWatchFinishWorkout))
                    .font(Theme.fontSans(Theme.type15, .semibold))
                    .foregroundStyle(Theme.accentDark)
                    .frame(maxWidth: .infinity)
                    .frame(height: Theme.space44)
                    .background(Theme.accent)
                    .clipShape(.rect(cornerRadius: Theme.buttonRadius))
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding(.horizontal, Theme.space8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
        .confirmationDialog(
            locale.string(.uiWatchFinishWorkoutConfirm),
            isPresented: $showEndConfirmation,
            titleVisibility: .visible
        ) {
            Button(locale.string(.uiWatchFinishWorkout), action: onConfirmEnd)
            Button(locale.string(.uiCancel), role: .cancel) {}
        }
    }
}
