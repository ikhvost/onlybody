/// Errors thrown when materializing a starter program against the exercise catalog.
nonisolated enum StarterProgramError: Error, Equatable, Sendable {
    case emptyProgram
    case missingExercises([String])
}
