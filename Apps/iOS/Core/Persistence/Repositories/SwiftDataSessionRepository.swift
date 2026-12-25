import Foundation
import SwiftData

/// Maps detached values to a private context and commits each aggregate atomically.
@MainActor
final class SwiftDataSessionRepository: SessionRepository {
    private let container: ModelContainer

    init(context: ModelContext) {
        self.container = context.container
        context.autosaveEnabled = false
    }

    func allSessions() async throws -> [SessionSnapshot] {
        let workContext = ModelContext(container)
        workContext.autosaveEnabled = false
        let descriptor = FetchDescriptor<Session>(sortBy: [SortDescriptor(\Session.date, order: .reverse)])
        return try workContext.fetch(descriptor).map { $0.snapshot() }
    }

    func save(_ value: SessionSnapshot) async throws {
        let workContext = ModelContext(container)
        workContext.autosaveEnabled = false
        do {
            let id = value.id
            var descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            let model = try workContext.fetch(descriptor).first ?? Session()
            if model.modelContext == nil { workContext.insert(model) }
            model.id = value.id
            model.date = value.date
            model.durationSeconds = value.durationSeconds
            model.workoutName = value.workoutName
            for item in model.items ?? [] { workContext.delete(item) }
            model.items = []
            for valueItem in value.items {
                let item = SessionItem()
                item.id = valueItem.id
                item.order = valueItem.order
                item.exerciseName = valueItem.exerciseName
                item.plannedSets = valueItem.plannedSets
                item.plannedReps = valueItem.plannedReps
                item.setReps = valueItem.setReps
                item.weightKg = valueItem.weightKg
                item.setWeightsKg = valueItem.setWeightsKg
                model.items?.append(item)
            }
            try workContext.save()
        } catch {
            workContext.rollback()
            throw error
        }
    }

    func delete(by id: UUID) async throws {
        let workContext = ModelContext(container)
        workContext.autosaveEnabled = false
        do {
            var descriptor = FetchDescriptor<Session>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            guard let model = try workContext.fetch(descriptor).first else { return }
            workContext.delete(model)
            try workContext.save()
        } catch {
            workContext.rollback()
            throw error
        }
    }
}
