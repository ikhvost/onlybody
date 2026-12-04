import Foundation

/// Minimal header decoded before the full backup payload to validate version and product.
nonisolated struct BackupHeader: Codable, Equatable, Sendable {
    var schemaVersion: Int
    var product: ProductBrand
}
