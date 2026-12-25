import Foundation

/// A curated starter preset that creates one or more editable workouts in one tap.
nonisolated struct StarterProgram: Identifiable, Sendable {
    let id: String
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let workouts: [StarterProgramWorkout]

    /// Unique scheduled days across all workouts in the program, ordered Monday through Sunday.
    var scheduledDays: [String] {
        let ordered = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let present = Set(workouts.flatMap(\.scheduledDays))
        return ordered.filter { present.contains($0) }
    }

    /// Total number of exercises across all workouts in the program.
    var totalExerciseCount: Int {
        workouts.reduce(0) { $0 + $1.items.count }
    }
}
