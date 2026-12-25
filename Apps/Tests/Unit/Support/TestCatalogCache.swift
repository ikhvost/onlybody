import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

/// Loads the bundled read-only exercise catalog once per test process so suites avoid repeated SQLite file copies.
@MainActor
enum TestCatalogCache {
    private static var cached: [ExerciseSnapshot]?

    static func exercises() throws -> [ExerciseSnapshot] {
        if let cached { return cached }
        let seed = try #require(Bundle.main.url(forResource: "default", withExtension: "store"))
        let loaded = try BundledExerciseCatalog.load(from: seed)
        cached = loaded
        return loaded
    }
}
