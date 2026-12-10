import Foundation

/// One editable manual workout created as part of a starter program.
nonisolated struct StarterProgramWorkout: Sendable {
    let name: LocalizedStringResource
    let scheduledDays: [String]
    let restSeconds: Int
    let items: [StarterProgramItem]
}
