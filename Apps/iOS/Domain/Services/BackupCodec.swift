import Foundation

/// Encodes and validates versioned JSON backup payloads.
nonisolated struct BackupCodec: Sendable {
    static let maxBackupBytes = 50 * 1024 * 1024

    func encode(_ backup: AppBackup) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(backup)
    }

    func decode(_ data: Data, expectedProduct: ProductBrand) throws -> AppBackup {
        guard data.count <= Self.maxBackupBytes else {
            throw BackupError.fileTooLarge
        }

        let header: BackupHeader
        do {
            header = try JSONDecoder().decode(BackupHeader.self, from: data)
        } catch {
            throw BackupError.invalidFormat
        }

        guard header.schemaVersion == AppBackup.currentSchemaVersion else {
            throw BackupError.unsupportedVersion(header.schemaVersion)
        }
        guard header.product == expectedProduct else {
            throw BackupError.wrongProduct(expected: expectedProduct, actual: header.product)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var backup: AppBackup
        do {
            backup = try decoder.decode(AppBackup.self, from: data)
        } catch {
            throw BackupError.invalidFormat
        }

        try validateUniqueIdentifiers(in: backup)

        let workoutIDs = Set(backup.workouts.map(\.id))
        backup.smartDailyVariants = backup.smartDailyVariants.filter { workoutIDs.contains($0.workoutID) }
        backup.settings.workoutReminderMinutes = WorkoutReminderTime(
            minutes: backup.settings.workoutReminderMinutes
        ).minutes
        backup.settings.weeklyStreakGoal = StreakCalculator.clampedWeeklyGoal(
            backup.settings.weeklyStreakGoal
        )

        return backup
    }

    private func validateUniqueIdentifiers(in backup: AppBackup) throws {
        guard Set(backup.workouts.map(\.id)).count == backup.workouts.count,
              Set(backup.sessions.map(\.id)).count == backup.sessions.count,
              Set(backup.smartDailyVariants.map(\.id)).count == backup.smartDailyVariants.count else {
            throw BackupError.invalidFormat
        }
    }
}
