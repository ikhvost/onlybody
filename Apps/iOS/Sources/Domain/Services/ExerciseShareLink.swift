import Foundation

/// Builds and parses Universal Links for sharing catalog exercises.
nonisolated struct ExerciseShareLink: Sendable {
    /// Shared Universal Link host serving AASA and App Store fallback redirects.
    static let host = "onlybody.app"

    /// Returns the brand-specific path prefix used to route Universal Links.
    static func pathPrefix(for brand: ProductBrand) -> String {
        switch brand {
        case .onlyBody: "ob"
        case .onlyWeights: "ow"
        }
    }

    /// Converts a canonical exercise key into a deterministic, locale-independent ASCII slug.
    static func slug(for canonicalName: String) -> String {
        var result = ""
        var pendingHyphen = false

        for scalar in canonicalName.unicodeScalars {
            let value = scalar.value
            if value >= 65 && value <= 90 {
                if pendingHyphen && !result.isEmpty { result.append("-") }
                pendingHyphen = false
                if let lower = UnicodeScalar(value + 32) {
                    result.unicodeScalars.append(lower)
                }
            } else if (value >= 97 && value <= 122) || (value >= 48 && value <= 57) {
                if pendingHyphen && !result.isEmpty { result.append("-") }
                pendingHyphen = false
                result.unicodeScalars.append(scalar)
            } else {
                pendingHyphen = true
            }
        }

        return result
    }

    /// Builds a shareable Universal Link for a catalog exercise, or `nil` for non-catalog entries.
    static func url(
        for canonicalName: String,
        brand: ProductBrand,
        catalogNames: Set<String> = Set(ExerciseLocalizationCatalog.resources.keys)
    ) -> URL? {
        guard catalogNames.contains(canonicalName) else { return nil }
        let exerciseSlug = slug(for: canonicalName)
        guard !exerciseSlug.isEmpty else { return nil }

        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = "/\(pathPrefix(for: brand))/e/\(exerciseSlug)"
        return components.url
    }

    /// Extracts and validates an exercise slug from an incoming Universal Link for the active brand.
    static func exerciseSlug(from url: URL, brand: ProductBrand) -> String? {
        guard url.scheme?.lowercased() == "https",
              url.host?.lowercased() == host else {
            return nil
        }

        let segments = url.pathComponents.filter { $0 != "/" }
        guard segments.count == 3,
              segments[0].lowercased() == pathPrefix(for: brand),
              segments[1].lowercased() == "e" else {
            return nil
        }

        let candidate = segments[2].lowercased()
        guard isValidSlug(candidate) else { return nil }
        return candidate
    }

    /// Finds the first exercise snapshot matching the supplied slug.
    static func match(slug: String, in exercises: [ExerciseSnapshot]) -> ExerciseSnapshot? {
        exercises.first { Self.slug(for: $0.name) == slug }
    }

    private static func isValidSlug(_ candidate: String) -> Bool {
        guard !candidate.isEmpty,
              !candidate.hasPrefix("-"),
              !candidate.hasSuffix("-"),
              !candidate.contains("--") else {
            return false
        }

        return candidate.unicodeScalars.allSatisfy { scalar in
            let value = scalar.value
            return (value >= 97 && value <= 122) || (value >= 48 && value <= 57) || value == 45
        }
    }
}
