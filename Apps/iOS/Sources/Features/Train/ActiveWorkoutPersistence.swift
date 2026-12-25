import Foundation
import Observation

/// Serializes active-workout recovery checkpoints and final session persistence.
@MainActor
@Observable
final class ActiveWorkoutPersistence {
    private let sessionsRepository: any SessionRepository
    private let activeWorkouts: (any ActiveWorkoutRepository)?

    private(set) var checkpointTask: Task<Void, Never>?
    private(set) var saveTask: Task<Void, Never>?
    private(set) var saveState: SessionSaveState = .idle
    private(set) var recoverySaveFailed = false

    var canClose: Bool { saveState == .saved || saveState == .noCompletedSets }

    init(
        sessionsRepository: any SessionRepository,
        activeWorkouts: (any ActiveWorkoutRepository)?
    ) {
        self.sessionsRepository = sessionsRepository
        self.activeWorkouts = activeWorkouts
    }

    var allowsCheckpoint: Bool {
        activeWorkouts != nil && (saveState == .idle || saveState == .failed)
    }

    /// Queues immutable checkpoints in order so an older write cannot overwrite newer progress.
    func enqueueCheckpoint(_ snapshot: ActiveWorkoutSnapshot) {
        guard let activeWorkouts, saveState == .idle || saveState == .failed else { return }
        let previous = checkpointTask
        checkpointTask = Task { [self] in
            await previous?.value
            do {
                try await activeWorkouts.save(snapshot)
                recoverySaveFailed = false
            } catch {
                recoverySaveFailed = true
            }
        }
    }

    func clearForDiscard() async -> Bool {
        await checkpointTask?.value
        do {
            try await activeWorkouts?.clear()
            return true
        } catch {
            recoverySaveFailed = true
            return false
        }
    }

    func beginSave(
        session: SessionSnapshot?,
        ensurePriorSessions: @escaping @MainActor () async -> Void,
        onSaved: @escaping @MainActor (SessionSnapshot) async -> Void,
        onFailure: @escaping @MainActor () -> Void
    ) {
        guard saveState != .saving, saveState != .saved, saveState != .noCompletedSets else { return }
        saveState = .saving
        guard let session else {
            saveTask = Task { [self] in
                await checkpointTask?.value
                do {
                    try await activeWorkouts?.clear()
                    saveState = .noCompletedSets
                } catch {
                    saveState = .failed
                    onFailure()
                }
            }
            return
        }
        saveTask = Task { [self] in
            do {
                await checkpointTask?.value
                await ensurePriorSessions()
                try await sessionsRepository.save(session)
                try await activeWorkouts?.clear()
                saveState = .saved
                await onSaved(session)
            } catch {
                saveState = .failed
                onFailure()
            }
        }
    }
}
