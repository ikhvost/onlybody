import SwiftUI

struct WatchIdleView: View {
    let appName: String
    let locale: Locale

    var body: some View {
        VStack(spacing: Theme.space10) {
            Text(appName)
                .font(Theme.fontSans(Theme.type18, .semibold))
                .foregroundStyle(Theme.accent)

            Text(locale.string(.uiWatchStartOnPhone))
                .font(Theme.fontSans(Theme.type14))
                .foregroundStyle(Theme.text2)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, Theme.space12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black)
    }
}
