import Foundation

/// The recovery file lives beside the product's store, including isolated UI-test stores.
@MainActor
struct FileActiveWorkoutRepository: ActiveWorkoutRepository {
    let url: URL

    func load() async throws -> ActiveWorkoutSnapshot? {
        guard FileManager.default.fileExists(atPath: url.path()) else { return nil }
        let snapshot = try JSONDecoder().decode(ActiveWorkoutSnapshot.self, from: Data(contentsOf: url))
        guard snapshot.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
        return snapshot
    }

    func save(_ snapshot: ActiveWorkoutSnapshot) async throws {
        try JSONEncoder().encode(snapshot).write(to: url, options: .atomic)
    }

    func clear() async throws {
        guard FileManager.default.fileExists(atPath: url.path()) else { return }
        try FileManager.default.removeItem(at: url)
    }
}
