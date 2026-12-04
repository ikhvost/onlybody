import Foundation

/// Temporary file generated for the system share sheet.
nonisolated struct BackupExportFile: Identifiable, Equatable, Sendable {
    let id: UUID
    let url: URL

    init(id: UUID = UUID(), url: URL) {
        self.id = id
        self.url = url
    }
}
