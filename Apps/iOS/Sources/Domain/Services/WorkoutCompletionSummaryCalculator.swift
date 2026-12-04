import Foundation

/// Derives interactive post-workout metrics, muscle heatmap, PRs, deltas, and streak activity.
nonisolated struct WorkoutCompletionSummaryCalculator: Sendable {
    func calculate(_ input: WorkoutCompletionSummaryInput) -> WorkoutCompletionSummary {
        let previousSessions = input.priorSessions.filter { $0.id != input.sessionID }
        let latestByName = LatestExercisePerformances().items(in: previousSessions)
        let historyByName = historicalItemsByName(in: previousSessions)
        let sortedItems = input.items.sorted { $0.order < $1.order }

        let completedItemsForMuscles = sortedItems.map { item in
            var copy = item
            copy.sets = completedSets(for: item.id, in: input.completedRows).count
            return copy
        }
        let muscleSummary = WorkoutMuscleSummaryCalculator().calculate(items: completedItemsForMuscles)

        let builtExercises = buildExercises(
            sortedItems: sortedItems,
            completedRows: input.completedRows,
            latestByName: latestByName,
            historyByName: historyByName
        )

        let completedSetCount = builtExercises.reduce(0) { $0 + $1.setReps.count }
        let plannedSetCount = sortedItems.reduce(0) { $0 + max(0, $1.sets) }
        let totalReps = builtExercises.reduce(0) { $0 + $1.totalReps }
        let totalVolumeKg = builtExercises.reduce(0) { $0 + $1.totalVolumeKg }
        let hasWeightedSets = builtExercises.contains { $0.hasWeightedSets }
        let allRecords = builtExercises.flatMap(\.records)

        let durationDelta = previousDurationDelta(
            workoutName: input.workoutName,
            durationSeconds: input.durationSeconds,
            previousSessions: previousSessions
        )

        let streakResult = computeStreakAndHeatmap(
            input: input,
            exercises: builtExercises,
            completedSetCount: completedSetCount,
            previousSessions: previousSessions
        )

        return WorkoutCompletionSummary(
            workoutName: input.workoutName,
            finishedAt: input.finishedAt,
            durationSeconds: input.durationSeconds,
            completedSets: completedSetCount,
            plannedSets: plannedSetCount,
            totalReps: totalReps,
            totalVolumeKg: totalVolumeKg,
            hasWeightedSets: hasWeightedSets,
            durationDeltaSeconds: durationDelta,
            muscleSummary: muscleSummary,
            exercises: builtExercises,
            records: allRecords,
            streakStats: streakResult.stats,
            isNewLongestStreak: streakResult.isNewLongest,
            streakIncreased: streakResult.increased,
            activityHeatmap: streakResult.heatmap
        )
    }

    private func buildExercises(
        sortedItems: [WorkoutItemSnapshot],
        completedRows: [WorkoutSetID: WorkoutSetDraft],
        latestByName: [String: [SessionItemSnapshot]],
        historyByName: [String: [SessionItemSnapshot]]
    ) -> [WorkoutCompletionExerciseItem] {
        var occurrences: [String: Int] = [:]
        var result: [WorkoutCompletionExerciseItem] = []

        for (displayOrder, item) in sortedItems.enumerated() {
            let name = item.exercise?.name ?? ""
            let occurrence = occurrences[name, default: 0]
            occurrences[name, default: 0] += 1

            let completed = completedSets(for: item.id, in: completedRows)
            guard !completed.isEmpty else { continue }

            let setReps = completed.map(\.reps)
            let setWeightsKg = completed.map(\.weightKg)
            let totalReps = setReps.reduce(0, +)
            let totalVolumeKg = completed.reduce(0.0) { partial, draft in
                draft.weightKg > 0 ? partial + Double(draft.reps) * draft.weightKg : partial
            }
            let maxWeightKg = setWeightsKg.max() ?? 0
            let maxSetReps = setReps.max() ?? 0

            let previousItem = previousOccurrenceItem(name: name, occurrence: occurrence, latestByName: latestByName)
            let delta = computeDelta(
                totalReps: totalReps,
                totalVolumeKg: totalVolumeKg,
                maxWeightKg: maxWeightKg,
                previousItem: previousItem
            )
            let draftItem = WorkoutCompletionExerciseItem(
                id: item.id,
                order: displayOrder,
                exerciseName: name,
                primaryMuscles: item.exercise?.primaryMuscles ?? [],
                supportingMuscles: item.exercise?.supportingMuscles ?? [],
                plannedSets: max(0, item.sets),
                setReps: setReps,
                setWeightsKg: setWeightsKg,
                totalReps: totalReps,
                totalVolumeKg: totalVolumeKg,
                maxWeightKg: maxWeightKg,
                delta: delta,
                records: []
            )
            let records = computeRecords(
                item: draftItem,
                maxSetReps: maxSetReps,
                priorPerformances: historyByName[name] ?? []
            )
            result.append(WorkoutCompletionExerciseItem(
                id: draftItem.id,
                order: draftItem.order,
                exerciseName: draftItem.exerciseName,
                primaryMuscles: draftItem.primaryMuscles,
                supportingMuscles: draftItem.supportingMuscles,
                plannedSets: draftItem.plannedSets,
                setReps: draftItem.setReps,
                setWeightsKg: draftItem.setWeightsKg,
                totalReps: draftItem.totalReps,
                totalVolumeKg: draftItem.totalVolumeKg,
                maxWeightKg: draftItem.maxWeightKg,
                delta: draftItem.delta,
                records: records
            ))
        }
        return result
    }

    private func completedSets(for itemID: UUID, in completedRows: [WorkoutSetID: WorkoutSetDraft]) -> [WorkoutSetDraft] {
        completedRows
            .filter { $0.key.itemID == itemID && $0.value.isDone }
            .sorted { $0.key.index < $1.key.index }
            .map(\.value)
    }

    private func historicalItemsByName(in sessions: [SessionSnapshot]) -> [String: [SessionItemSnapshot]] {
        var result: [String: [SessionItemSnapshot]] = [:]
        for session in sessions {
            for item in session.items where !item.exerciseName.isEmpty && !item.setReps.isEmpty {
                result[item.exerciseName, default: []].append(item)
            }
        }
        return result
    }

    private func previousOccurrenceItem(
        name: String,
        occurrence: Int,
        latestByName: [String: [SessionItemSnapshot]]
    ) -> SessionItemSnapshot? {
        guard let list = latestByName[name], !list.isEmpty else { return nil }
        return list[min(occurrence, list.count - 1)]
    }

    private func computeDelta(
        totalReps: Int,
        totalVolumeKg: Double,
        maxWeightKg: Double,
        previousItem: SessionItemSnapshot?
    ) -> WorkoutCompletionExerciseDelta? {
        guard let previousItem, !previousItem.setReps.isEmpty else { return nil }
        let prevReps = previousItem.setReps.reduce(0, +)
        let prevVolume = sessionItemVolumeKg(previousItem)
        let prevMaxWeight = sessionItemMaxWeightKg(previousItem)

        let volumeDelta: Double? = (totalVolumeKg > 0 || prevVolume > 0) ? (totalVolumeKg - prevVolume) : nil
        let weightDelta: Double? = (maxWeightKg > 0 || prevMaxWeight > 0) ? (maxWeightKg - prevMaxWeight) : nil
        return WorkoutCompletionExerciseDelta(
            repsDelta: totalReps - prevReps,
            volumeKgDelta: volumeDelta,
            maxWeightKgDelta: weightDelta
        )
    }

    private func computeRecords(
        item: WorkoutCompletionExerciseItem,
        maxSetReps: Int,
        priorPerformances: [SessionItemSnapshot]
    ) -> [WorkoutCompletionRecord] {
        guard !item.exerciseName.isEmpty, !priorPerformances.isEmpty else { return [] }
        let bestPrevMaxWeight = priorPerformances.map(sessionItemMaxWeightKg).max() ?? 0
        let bestPrevMaxSetReps = priorPerformances.compactMap { $0.setReps.max() }.max() ?? 0
        let bestPrevVolumeKg = priorPerformances.map(sessionItemVolumeKg).max() ?? 0
        let bestPrevTotalReps = priorPerformances.map { $0.setReps.reduce(0, +) }.max() ?? 0

        var records: [WorkoutCompletionRecord] = []
        if item.maxWeightKg > 0 && item.maxWeightKg > bestPrevMaxWeight + 0.001 {
            records.append(WorkoutCompletionRecord(
                id: "\(item.id.uuidString).\(WorkoutCompletionRecordKind.maxWeight.rawValue)",
                exerciseName: item.exerciseName,
                kind: .maxWeight,
                value: item.maxWeightKg,
                previousValue: bestPrevMaxWeight > 0 ? bestPrevMaxWeight : nil,
                isWeighted: true
            ))
        }
        if maxSetReps > 0 && maxSetReps > bestPrevMaxSetReps {
            records.append(WorkoutCompletionRecord(
                id: "\(item.id.uuidString).\(WorkoutCompletionRecordKind.maxSetReps.rawValue)",
                exerciseName: item.exerciseName,
                kind: .maxSetReps,
                value: Double(maxSetReps),
                previousValue: bestPrevMaxSetReps > 0 ? Double(bestPrevMaxSetReps) : nil,
                isWeighted: false
            ))
        }
        if records.isEmpty {
            if item.maxWeightKg > 0 || bestPrevVolumeKg > 0 {
                if item.totalVolumeKg > bestPrevVolumeKg + 0.01 {
                    records.append(WorkoutCompletionRecord(
                        id: "\(item.id.uuidString).\(WorkoutCompletionRecordKind.exerciseVolume.rawValue)",
                        exerciseName: item.exerciseName,
                        kind: .exerciseVolume,
                        value: item.totalVolumeKg,
                        previousValue: bestPrevVolumeKg > 0 ? bestPrevVolumeKg : nil,
                        isWeighted: true
                    ))
                }
            } else if item.totalReps > bestPrevTotalReps {
                records.append(WorkoutCompletionRecord(
                    id: "\(item.id.uuidString).\(WorkoutCompletionRecordKind.exerciseVolume.rawValue)",
                    exerciseName: item.exerciseName,
                    kind: .exerciseVolume,
                    value: Double(item.totalReps),
                    previousValue: bestPrevTotalReps > 0 ? Double(bestPrevTotalReps) : nil,
                    isWeighted: false
                ))
            }
        }
        return records
    }

    private func sessionItemMaxWeightKg(_ item: SessionItemSnapshot) -> Double {
        let perSetMax = item.setWeightsKg?.max() ?? 0
        return max(perSetMax, item.weightKg ?? 0)
    }

    private func sessionItemVolumeKg(_ item: SessionItemSnapshot) -> Double {
        var volume = 0.0
        for index in item.setReps.indices {
            let weight = item.weightForSet(at: index) ?? item.weightKg ?? 0
            if weight > 0 {
                volume += Double(item.setReps[index]) * weight
            }
        }
        return volume
    }

    private func previousDurationDelta(
        workoutName: String,
        durationSeconds: Int,
        previousSessions: [SessionSnapshot]
    ) -> Int? {
        guard !workoutName.isEmpty, durationSeconds > 0 else { return nil }
        let matching = previousSessions
            .filter { $0.workoutName == workoutName && $0.durationSeconds > 0 }
            .sorted { $0.date > $1.date }
        guard let latest = matching.first else { return nil }
        return durationSeconds - latest.durationSeconds
    }

    private func computeStreakAndHeatmap(
        input: WorkoutCompletionSummaryInput,
        exercises: [WorkoutCompletionExerciseItem],
        completedSetCount: Int,
        previousSessions: [SessionSnapshot]
    ) -> (stats: StreakStats, isNewLongest: Bool, increased: Bool, heatmap: ActivityHeatmap) {
        let streakCalculator = StreakCalculator()
        let previousStats = streakCalculator.calculate(
            sessions: previousSessions,
            today: input.finishedAt,
            calendar: input.calendar
        )
        var sessionsForStats = previousSessions
        if completedSetCount > 0 {
            let syntheticItems = exercises.enumerated().map { idx, item in
                SessionItemSnapshot(
                    order: idx,
                    exerciseName: item.exerciseName,
                    plannedSets: item.plannedSets,
                    plannedReps: item.setReps.first ?? 0,
                    setReps: item.setReps,
                    weightKg: item.setWeightsKg.last ?? 0,
                    setWeightsKg: item.setWeightsKg
                )
            }
            sessionsForStats.append(SessionSnapshot(
                id: input.sessionID,
                date: input.finishedAt,
                durationSeconds: input.durationSeconds,
                workoutName: input.workoutName,
                items: syntheticItems
            ))
        }
        let stats = streakCalculator.calculate(
            sessions: sessionsForStats,
            today: input.finishedAt,
            calendar: input.calendar
        )
        let increased = stats.current > previousStats.current
        let isNewLongest = stats.current > 0 && stats.current > previousStats.longest
        let heatmap = ActivityHeatmapCalculator().calculate(
            sessions: sessionsForStats,
            weeks: 12,
            today: input.finishedAt,
            calendar: input.calendar
        )
        return (stats, isNewLongest, increased, heatmap)
    }
}
