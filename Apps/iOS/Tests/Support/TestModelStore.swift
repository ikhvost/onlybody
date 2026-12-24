import Foundation
import SwiftData
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

/// Shared SwiftData container and temporary directory helpers for isolated repository integration tests.
@MainActor
enum TestModelStore {
    static func makeInMemory() throws -> ModelContainer {
        try ModelContainer(
            for: Exercise.self,
            Workout.self,
            WorkoutItem.self,
            SmartWorkoutSettingsRecord.self,
            SmartDailyVariantRecord.self,
            Session.self,
            SessionItem.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    static func makeContainer(at url: URL) throws -> ModelContainer {
        try ModelContainer(
            for: Exercise.self,
            Workout.self,
            WorkoutItem.self,
            SmartWorkoutSettingsRecord.self,
            SmartDailyVariantRecord.self,
            Session.self,
            SessionItem.self,
            configurations: ModelConfiguration(url: url)
        )
    }

    static func withTemporaryDirectory<T>(_ body: (URL) async throws -> T) async throws -> T {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        return try await body(directory)
    }

    static func withTemporaryDirectory<T>(_ body: (URL) throws -> T) throws -> T {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        return try body(directory)
    }
}
