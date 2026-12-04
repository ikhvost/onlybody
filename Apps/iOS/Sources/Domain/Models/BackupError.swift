import Foundation

/// Domain errors raised when validating, encoding, or exporting local backup data.
nonisolated enum BackupError: Error, Equatable, Sendable {
    case invalidFormat
    case fileTooLarge
    case unsupportedVersion(Int)
    case wrongProduct(expected: ProductBrand, actual: ProductBrand)
    case noHistoryToExport
}
