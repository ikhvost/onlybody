import Foundation

/// Formats completed training sessions as RFC 4180 CSV with UTF-8 BOM for spreadsheet compatibility.
nonisolated struct HistoryCSVExporter: Sendable {
    private static let header = "date,workout,duration_seconds,exercise,set,reps,weight,weight_unit"
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    func export(
        sessions: [SessionSnapshot],
        weightUnit: WeightUnit,
        locale: Locale,
        timeZone: TimeZone = .current
    ) throws -> Data {
        let sortedSessions = sessions.sorted { lhs, rhs in
            if lhs.date != rhs.date {
                return lhs.date > rhs.date
            }
            return lhs.id.uuidString < rhs.id.uuidString
        }

        var rows: [String] = []
        let dateStyle = Date.ISO8601FormatStyle(timeZone: timeZone)

        for session in sortedSessions {
            let dateString = session.date.formatted(dateStyle)
            let durationString = String(session.durationSeconds)
            let sortedItems = session.items.sorted { $0.order < $1.order }

            for item in sortedItems {
                let exerciseTitle = CatalogLocalization.exercise(item.exerciseName, locale: locale)
                for (index, reps) in item.setReps.enumerated() {
                    let (weightString, unitString) = formattedWeight(
                        item.weightForSet(at: index) ?? item.weightKg,
                        unit: weightUnit
                    )
                    let fields = [
                        dateString,
                        session.workoutName,
                        durationString,
                        exerciseTitle,
                        String(index + 1),
                        String(reps),
                        weightString,
                        unitString
                    ]
                    rows.append(fields.map(escapeCSVField).joined(separator: ","))
                }
            }
        }

        guard !rows.isEmpty else {
            throw BackupError.noHistoryToExport
        }

        let content = "\u{FEFF}" + ([Self.header] + rows).joined(separator: "\r\n")
        return Data(content.utf8)
    }

    private func formattedWeight(_ weightKg: Double?, unit: WeightUnit) -> (String, String) {
        guard let weightKg, weightKg > 0 else {
            return ("", "")
        }
        let converted = unit.value(fromKilograms: weightKg)
        let formatted = converted.formatted(
            .number.precision(.fractionLength(0...2)).grouping(.never).locale(Self.posixLocale)
        )
        return (formatted, unit.rawValue)
    }

    private func escapeCSVField(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else {
            return field
        }
        let escaped = field.replacing("\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
