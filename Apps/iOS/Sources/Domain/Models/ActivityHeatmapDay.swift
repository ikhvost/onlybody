import Foundation

/// One calendar cell inside a Monday-anchored activity heatmap.
nonisolated struct ActivityHeatmapDay: Identifiable, Equatable, Sendable {
    let date: Date
    let isToday: Bool
    let isFuture: Bool
    let sessionCount: Int
    let workoutNames: [String]
    let totalDurationSeconds: Int

    var id: Date { date }
    var isActive: Bool { sessionCount > 0 }
}
