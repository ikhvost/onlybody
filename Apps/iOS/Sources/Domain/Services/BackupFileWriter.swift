import Foundation

/// Writes and cleans up temporary export files presented through the system share sheet.
nonisolated struct BackupFileWriter: Sendable {
    let baseDirectory: URL

    init(baseDirectory: URL = URL.temporaryDirectory.appending(path: "Exports")) {
        self.baseDirectory = baseDirectory
    }

    func writeBackup(
        data: Data,
        productName: String,
        date: Date,
        calendar: Calendar = .current
    ) throws -> BackupExportFile {
        let filename = "\(safeProductName(productName))-backup-\(dayStamp(for: date, calendar: calendar)).json"
        return try write(data: data, filename: filename)
    }

    func writeHistoryCSV(
        data: Data,
        productName: String,
        date: Date,
        calendar: Calendar = .current
    ) throws -> BackupExportFile {
        let filename = "\(safeProductName(productName))-history-\(dayStamp(for: date, calendar: calendar)).csv"
        return try write(data: data, filename: filename)
    }

    func remove(_ file: BackupExportFile) {
        try? FileManager.default.removeItem(at: file.url.deletingLastPathComponent())
    }

    private func write(data: Data, filename: String) throws -> BackupExportFile {
        let exportID = UUID()
        let folder = baseDirectory.appending(path: exportID.uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let fileURL = folder.appending(path: filename)
        try data.write(to: fileURL, options: .atomic)
        return BackupExportFile(id: exportID, url: fileURL)
    }

    private func dayStamp(for date: Date, calendar: Calendar) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let posix = Locale(identifier: "en_US_POSIX")
        let year = (components.year ?? 0).formatted(.number.precision(.integerLength(4)).grouping(.never).locale(posix))
        let month = (components.month ?? 1).formatted(.number.precision(.integerLength(2)).grouping(.never).locale(posix))
        let day = (components.day ?? 1).formatted(.number.precision(.integerLength(2)).grouping(.never).locale(posix))
        return "\(year)-\(month)-\(day)"
    }

    private func safeProductName(_ name: String) -> String {
        let sanitized = name.replacing("/", with: "-").trimmingCharacters(in: .whitespacesAndNewlines)
        return sanitized.isEmpty ? "Backup" : sanitized
    }
}
