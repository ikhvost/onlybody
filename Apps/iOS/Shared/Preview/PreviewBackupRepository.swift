#if DEBUG
import Foundation

/// Fixed fixtures; previews never open a persistent store.
struct PreviewBackupRepository: BackupRepository {
    var store = BackupStoreSnapshot(
        workouts: PreviewWorkoutRepository().workouts,
        sessions: PreviewSessionRepository().sessions,
        smartDailyVariants: PreviewSmartDailyVariantRepository().variants
    )

    func exportStore() async throws -> BackupStoreSnapshot {
        store
    }

    func replaceStore(with snapshot: BackupStoreSnapshot) async throws {}
}
#endif
