import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor struct SessionDetailViewModelTests {
    @Test func weightFollowsTheDisplayUnitWithoutChangingSavedResults() {
        let preferences = WorkoutPreferences()
        let item = SessionItemSnapshot(exerciseName: "Press", setReps: [8], setWeightsKg: [50])
        let model = SessionDetailViewModel(session: SessionSnapshot(items: [item]), preferences: preferences)
        #expect(model.weightText(kilograms: 50) == "50 kg")
        preferences.weightUnit = .pounds
        #expect(model.weightText(kilograms: 50).hasSuffix(" lb"))
        #expect(model.session.items.first?.setWeightsKg == [50])
        #expect(model.weightText(kilograms: nil) == "—")
    }

    @Test func applyUpdatesSessionInPlace() {
        let original = SessionSnapshot(durationSeconds: 600, workoutName: "Push")
        let model = SessionDetailViewModel(session: original)
        var updated = original
        updated.durationSeconds = 900
        model.apply(updated)
        #expect(model.session.durationSeconds == 900)
    }

    @Test func deleteRemovesSessionAndHandlesRepositoryFailure() async {
        let repository = MockSessionRepository()
        let session = SessionSnapshot(workoutName: "Upper")
        repository.stubbedSessions = [session]
        let model = SessionDetailViewModel(session: session, sessions: repository)
        #expect(model.canDelete)

        repository.shouldThrow = true
        #expect(await model.delete() == false)
        #expect(repository.deletedIDs.isEmpty)
        #expect(model.errorMessage != nil)
        #expect(!model.isDeleting)

        model.clearError()
        #expect(model.errorMessage == nil)

        repository.shouldThrow = false
        #expect(await model.delete())
        #expect(repository.deletedIDs == [session.id])
        #expect(repository.stubbedSessions.isEmpty)
        #expect(model.errorMessage == nil)
    }
}
