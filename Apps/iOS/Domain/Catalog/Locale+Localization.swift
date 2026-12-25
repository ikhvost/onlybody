import Foundation

extension Locale {
    /// Resolves a catalog resource for a caller that needs a String outside SwiftUI's Text.
    nonisolated func string(_ resource: LocalizedStringResource) -> String {
        var resource = resource
        resource.locale = self
        return String(localized: resource)
    }
}
