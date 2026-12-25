import Foundation
import SwiftData

/// Exports and atomically replaces persisted user data on a fresh private context.
@MainActor
final class SwiftDataBackupRepository: BackupRepository {
    private let container: ModelContainer
    private let catalog: [ExerciseSnapshot]

    init(container: ModelContainer, catalog: [ExerciseSnapshot] = []) {
        self.container = container
        self.catalog = catalog
    }

    func exportStore() async throws -> BackupStoreSnapshot {
        let context = ModelContext(container)
        context.autosaveEnabled = false

        let settingsRecords = try context.fetch(FetchDescriptor<SmartWorkoutSettingsRecord>())
        var settingsByWorkoutID: [UUID: SmartWorkoutSettings] = [:]
        let decoder = JSONDecoder()
        for record in settingsRecords {
            settingsByWorkoutID[record.workoutID] = try decoder.decode(
                SmartWorkoutSettings.self,
                from: record.payload
            )
        }

        let workouts = try context.fetch(
            FetchDescriptor<Workout>(sortBy: [SortDescriptor(\Workout.name)])
        ).map { model -> WorkoutSnapshot in
            var result = model.snapshot()
            result.smartSettings = settingsByWorkoutID[model.id]
            return result
        }

        let sessions = try context.fetch(
            FetchDescriptor<Session>(sortBy: [SortDescriptor(\Session.date, order: .reverse)])
        ).map { $0.snapshot() }

        let variantRecords = try context.fetch(
            FetchDescriptor<SmartDailyVariantRecord>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        )
        let variants = try variantRecords.map { record in
            try decoder.decode(SmartDailyVariant.self, from: record.payload)
        }

        return BackupStoreSnapshot(
            workouts: workouts,
            sessions: sessions,
            smartDailyVariants: variants
        )
    }

    func replaceStore(with snapshot: BackupStoreSnapshot) async throws {
        let context = ModelContext(container)
        context.autosaveEnabled = false

        do {
            let existingExercises = try context.fetch(FetchDescriptor<Exercise>())
            var exercisesByName: [String: Exercise] = [:]
            var usedExerciseIDs: Set<UUID> = []
            for exercise in existingExercises {
                if exercisesByName[exercise.name] == nil {
                    exercisesByName[exercise.name] = exercise
                }
                usedExerciseIDs.insert(exercise.id)
            }

            try replaceWorkouts(
                snapshot.workouts,
                in: context,
                exercisesByName: &exercisesByName,
                usedExerciseIDs: &usedExerciseIDs
            )
            try replaceSmartSettings(for: snapshot.workouts, in: context)
            try replaceDailyVariants(
                snapshot.smartDailyVariants,
                in: context,
                exercisesByName: &exercisesByName,
                usedExerciseIDs: &usedExerciseIDs
            )
            try replaceSessions(snapshot.sessions, in: context)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func replaceWorkouts(
        _ workouts: [WorkoutSnapshot],
        in context: ModelContext,
        exercisesByName: inout [String: Exercise],
        usedExerciseIDs: inout Set<UUID>
    ) throws {
        let existing = try context.fetch(FetchDescriptor<Workout>())
        let incomingIDs = Set(workouts.map(\.id))
        var existingByID: [UUID: Workout] = [:]
        for model in existing {
            if incomingIDs.contains(model.id), existingByID[model.id] == nil {
                existingByID[model.id] = model
            } else {
                context.delete(model)
            }
        }

        for value in workouts {
            let model = existingByID[value.id] ?? Workout()
            if model.modelContext == nil {
                context.insert(model)
            }
            model.id = value.id
            model.name = value.name
            model.mode = value.mode
            model.targetMuscleGroups = value.targetMuscleGroups
            model.scheduledDays = value.scheduledDays
            model.durationMinutes = value.durationMinutes
            model.restSeconds = value.restSeconds

            for oldItem in model.items ?? [] {
                context.delete(oldItem)
            }
            model.items = []
            for valueItem in value.items {
                let item = WorkoutItem()
                item.id = valueItem.id
                item.order = valueItem.order
                item.sets = valueItem.sets
                item.targetReps = valueItem.targetReps
                item.restSeconds = valueItem.restSeconds
                if let exercise = valueItem.exercise {
                    item.exercise = resolveExercise(
                        exercise,
                        in: context,
                        exercisesByName: &exercisesByName,
                        usedExerciseIDs: &usedExerciseIDs
                    )
                }
                item.workout = model
                model.items?.append(item)
            }
        }
    }

    private func replaceSmartSettings(for workouts: [WorkoutSnapshot], in context: ModelContext) throws {
        let incomingSettings: [(UUID, SmartWorkoutSettings)] = workouts.compactMap { workout in
            guard let settings = workout.smartSettings else { return nil }
            return (workout.id, settings)
        }
        let incomingWorkoutIDs = Set(incomingSettings.map(\.0))
        let existing = try context.fetch(FetchDescriptor<SmartWorkoutSettingsRecord>())
        var existingByWorkoutID: [UUID: SmartWorkoutSettingsRecord] = [:]
        for record in existing {
            if incomingWorkoutIDs.contains(record.workoutID), existingByWorkoutID[record.workoutID] == nil {
                existingByWorkoutID[record.workoutID] = record
            } else {
                context.delete(record)
            }
        }

        let encoder = JSONEncoder()
        for (workoutID, settings) in incomingSettings {
            let record = existingByWorkoutID[workoutID] ?? SmartWorkoutSettingsRecord()
            if record.modelContext == nil {
                context.insert(record)
            }
            record.workoutID = workoutID
            record.payload = try encoder.encode(settings)
        }
    }

    private func replaceDailyVariants(
        _ variants: [SmartDailyVariant],
        in context: ModelContext,
        exercisesByName: inout [String: Exercise],
        usedExerciseIDs: inout Set<UUID>
    ) throws {
        let incomingKeys = Set(variants.map(\.id))
        let existing = try context.fetch(FetchDescriptor<SmartDailyVariantRecord>())
        var existingByKey: [String: SmartDailyVariantRecord] = [:]
        for record in existing {
            if incomingKeys.contains(record.key), existingByKey[record.key] == nil {
                existingByKey[record.key] = record
            } else {
                context.delete(record)
            }
        }

        let encoder = JSONEncoder()
        for variant in variants {
            var remapped = variant
            remapped.items = variant.items.map { item in
                var copy = item
                if let exercise = item.exercise {
                    copy.exercise = resolveExercise(
                        exercise,
                        in: context,
                        exercisesByName: &exercisesByName,
                        usedExerciseIDs: &usedExerciseIDs
                    ).snapshot()
                }
                return copy
            }
            let record = existingByKey[remapped.id] ?? SmartDailyVariantRecord()
            if record.modelContext == nil {
                context.insert(record)
            }
            record.key = remapped.id
            record.workoutID = remapped.workoutID
            record.localDay = remapped.localDay
            record.settingsRevision = remapped.settingsRevision
            record.createdAt = remapped.createdAt
            record.payload = try encoder.encode(remapped)
        }
    }

    private func replaceSessions(_ sessions: [SessionSnapshot], in context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<Session>())
        let incomingIDs = Set(sessions.map(\.id))
        var existingByID: [UUID: Session] = [:]
        for model in existing {
            if incomingIDs.contains(model.id), existingByID[model.id] == nil {
                existingByID[model.id] = model
            } else {
                context.delete(model)
            }
        }

        for value in sessions {
            let model = existingByID[value.id] ?? Session()
            if model.modelContext == nil {
                context.insert(model)
            }
            model.id = value.id
            model.date = value.date
            model.durationSeconds = value.durationSeconds
            model.workoutName = value.workoutName

            for oldItem in model.items ?? [] {
                context.delete(oldItem)
            }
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
        }
    }

    private func resolveExercise(
        _ value: ExerciseSnapshot,
        in context: ModelContext,
        exercisesByName: inout [String: Exercise],
        usedExerciseIDs: inout Set<UUID>
    ) -> Exercise {
        if let existing = exercisesByName[value.name] {
            return existing
        }
        let template = catalog.first(where: { $0.name == value.name }) ?? value
        let resolvedID = usedExerciseIDs.contains(template.id) ? UUID() : template.id
        let model = Exercise()
        model.id = resolvedID
        model.name = template.name
        model.primaryMuscle = template.primaryMuscle
        model.secondaryMuscles = template.secondaryMuscles
        model.equipment = template.equipment
        model.frequencyPreference = template.frequencyPreference
        context.insert(model)
        exercisesByName[model.name] = model
        usedExerciseIDs.insert(resolvedID)
        return model
    }
}
