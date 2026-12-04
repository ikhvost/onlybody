import Foundation
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
final class MockBackupRepository: BackupRepository {
    var stubbedStore = BackupStoreSnapshot(workouts: [], sessions: [], smartDailyVariants: [])
    var shouldThrowExport = false
    var shouldThrowReplace = false
    var replacedStores: [BackupStoreSnapshot] = []

    func exportStore() async throws -> BackupStoreSnapshot {
        if shouldThrowExport {
            throw TestError.expectedFailure
        }
        return stubbedStore
    }

    func replaceStore(with snapshot: BackupStoreSnapshot) async throws {
        if shouldThrowReplace {
            throw TestError.expectedFailure
        }
        replacedStores.append(snapshot)
        stubbedStore = snapshot
    }
}
