import SwiftUI

/// Bridges temporary export files to `UIActivityViewController` without nested SwiftUI sheet chrome.
struct ShareSheetBridge: UIViewControllerRepresentable {
    let file: BackupExportFile?
    let onComplete: () -> Void

    func makeUIViewController(context: Context) -> ShareSheetController {
        ShareSheetController()
    }

    func updateUIViewController(_ controller: ShareSheetController, context: Context) {
        controller.onComplete = onComplete
        controller.present(file)
    }

    static func dismantleUIViewController(_ controller: ShareSheetController, coordinator: ()) {
        controller.onComplete = {}
    }
}
