import Foundation

/// Monday-anchored 7-row activity calendar grid for the trailing `weeks` span.
nonisolated struct ActivityHeatmap: Equatable, Sendable {
    let weeks: Int
    let rows: [[ActivityHeatmapDay]]
    let todayRow: Int
    let todayColumn: Int

    var activeDays: Int {
        rows.lazy.flatMap { $0 }.filter(\.isActive).count
    }

    var grid: [[Bool]] {
        rows.map { row in row.map(\.isActive) }
    }

    var todayDay: ActivityHeatmapDay? {
        guard rows.indices.contains(todayRow), rows[todayRow].indices.contains(todayColumn) else { return nil }
        return rows[todayRow][todayColumn]
    }
}
