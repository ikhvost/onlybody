import UIKit

/// Recognizers accept pans only inside this row, reserving the screen edge for back navigation.
final class WorkoutSetSwipeController: UIViewController, UIGestureRecognizerDelegate {
    var isEnabled = false
    var isOpen = false
    var onBegan: () -> Void = {}
    var onChanged: (CGFloat, CGFloat) -> Void = { _, _ in }
    var onEnded: (CGFloat, CGFloat) -> Void = { _, _ in }
    var onClose: () -> Void = {}
    private weak var host: UIWindow?
    private lazy var pan: UIPanGestureRecognizer = {
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan))
        gesture.maximumNumberOfTouches = 1
        gesture.delegate = self
        return gesture
    }()
    private lazy var outsideTap: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(close))
        gesture.cancelsTouchesInView = false
        gesture.delegate = self
        return gesture
    }()

    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); attach() }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); attach() }
    override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); detach() }

    func attach() {
        guard let window = viewIfLoaded?.window, host !== window else { return }
        detach()
        host = window
        window.addGestureRecognizer(pan)
        window.addGestureRecognizer(outsideTap)
    }

    func detach() {
        host?.removeGestureRecognizer(pan)
        host?.removeGestureRecognizer(outsideTap)
        host = nil
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard isEnabled, viewIfLoaded?.window != nil else { return false }
        let inside = view.bounds.contains(touch.location(in: view))
        if gestureRecognizer === outsideTap { return isOpen && !inside }
        guard let host else { return false }
        let location = touch.location(in: host)
        let backEdgeDistance = host.effectiveUserInterfaceLayoutDirection == .rightToLeft ? host.bounds.maxX - location.x : location.x
        return inside && backEdgeDistance > Theme.setBackSwipeStartWidth
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer === pan else { return isOpen }
        let velocity = pan.velocity(in: view)
        return isEnabled && abs(velocity.x) > abs(velocity.y) * Theme.swipeDirectionRatio && (isOpen || velocity.x > 0)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        gestureRecognizer === pan && otherGestureRecognizer is UIPanGestureRecognizer
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        gestureRecognizer === outsideTap
    }

    @objc private func close() { onClose() }

    @objc private func handlePan() {
        let translation = pan.translation(in: view).x
        let width = view.bounds.width
        switch pan.state {
        case .began: onBegan(); onChanged(translation, width)
        case .changed: onChanged(translation, width)
        case .ended: onEnded(translation, width)
        case .cancelled, .failed: onClose()
        default: break
        }
    }
}
