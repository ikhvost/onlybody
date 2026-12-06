import UIKit

/// Slides the current screen with the finger and reveals the previous screen underneath.
final class BackSwipeAnimator: NSObject, UIViewControllerAnimatedTransitioning {
    func transitionDuration(using transitionContext: (any UIViewControllerContextTransitioning)?) -> TimeInterval {
        Theme.backSwipeDuration
    }

    func animateTransition(using transitionContext: any UIViewControllerContextTransitioning) {
        guard let from = transitionContext.view(forKey: .from),
              let to = transitionContext.view(forKey: .to),
              let destination = transitionContext.viewController(forKey: .to) else {
            transitionContext.completeTransition(false)
            return
        }
        let container = transitionContext.containerView
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        let direction: CGFloat = container.effectiveUserInterfaceLayoutDirection == .rightToLeft ? -1 : 1
        let width = container.bounds.width * direction
        to.frame = transitionContext.finalFrame(for: destination)
        container.insertSubview(to, belowSubview: from)
        if reduceMotion {
            to.transform = .identity
            from.transform = .identity
            UIView.animate(withDuration: transitionDuration(using: transitionContext), delay: 0, options: .curveLinear) {
                from.alpha = 0
            } completion: { _ in
                from.alpha = 1
                transitionContext.completeTransition(!transitionContext.transitionWasCancelled)
            }
            return
        }
        to.transform = CGAffineTransform(translationX: -width * Theme.backSwipeParallax, y: 0)
        UIView.animate(withDuration: transitionDuration(using: transitionContext), delay: 0, options: .curveLinear) {
            from.transform = CGAffineTransform(translationX: width, y: 0)
            to.transform = .identity
        } completion: { _ in
            from.transform = .identity
            to.transform = .identity
            transitionContext.completeTransition(!transitionContext.transitionWasCancelled)
        }
    }
}
