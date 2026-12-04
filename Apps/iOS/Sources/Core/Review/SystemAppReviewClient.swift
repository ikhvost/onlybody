import StoreKit
import UIKit

/// Presents the native StoreKit review prompt in the active foreground window scene.
@MainActor
struct SystemAppReviewClient: AppReviewClient {
    @discardableResult
    func requestReview() -> Bool {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) else {
            return false
        }
        AppStore.requestReview(in: scene)
        return true
    }
}
