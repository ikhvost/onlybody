import UIKit

/// Presents the system share sheet directly from the active hosting controller.
final class ShareSheetController: UIViewController {
    var onComplete: () -> Void = {}
    private var pendingFile: BackupExportFile?
    private var presentedFileID: UUID?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentIfNeeded()
    }

    func present(_ file: BackupExportFile?) {
        pendingFile = file
        if file == nil {
            presentedFileID = nil
        }
        presentIfNeeded()
    }

    private func presentIfNeeded() {
        guard let file = pendingFile,
              presentedFileID != file.id,
              viewIfLoaded?.window != nil,
              let host = parent ?? Optional(self),
              host.presentedViewController == nil else {
            return
        }

        presentedFileID = file.id
        let activityController = UIActivityViewController(activityItems: [file.url], applicationActivities: nil)
        if let popover = activityController.popoverPresentationController {
            popover.sourceView = host.view
            popover.sourceRect = CGRect(
                x: host.view.bounds.midX,
                y: host.view.bounds.midY,
                width: 1,
                height: 1
            )
            popover.permittedArrowDirections = []
        }
        activityController.completionWithItemsHandler = { [weak self] _, _, _, _ in
            Task { @MainActor [weak self] in
                self?.pendingFile = nil
                self?.presentedFileID = nil
                self?.onComplete()
            }
        }
        host.present(activityController, animated: true)
    }
}
