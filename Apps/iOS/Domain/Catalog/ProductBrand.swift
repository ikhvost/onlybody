import Foundation

/// Identifies the active app variant without product compilation flags in shared UI.
nonisolated enum ProductBrand: String, Sendable, Equatable, Codable {
    case onlyBody
    case onlyWeights
}
