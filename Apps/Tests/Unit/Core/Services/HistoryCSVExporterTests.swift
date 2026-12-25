import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct HistoryCSVExporterTests {
    private let exporter = HistoryCSVExporter()

    @Test func throwsWhenNoSessionsOrNoCompletedSetsExist() {
        #expect(throws: BackupError.noHistoryToExport) {
            try exporter.export(sessions: [], weightUnit: .kilograms, locale: Locale(identifier: "en"))
        }

        let emptySession = SessionSnapshot(
            date: Date(timeIntervalSince1970: 1_764_800_000),
            durationSeconds: 300,
            workoutName: "Empty",
            items: [SessionItemSnapshot(order: 0, exerciseName: "Custom Move", setReps: [])]
        )
        #expect(throws: BackupError.noHistoryToExport) {
            try exporter.export(sessions: [emptySession], weightUnit: .kilograms, locale: Locale(identifier: "en"))
        }
    }

    @Test func exportsBOMCRLFOneRowPerSetWithLocalizationUnitConversionAndRFC4180Escaping() throws {
        let olderDate = Date(timeIntervalSince1970: 1_764_700_000)
        let newerDate = Date(timeIntervalSince1970: 1_764_800_000)
        let knownExercise = knownCatalogExerciseKey()

        let older = SessionSnapshot(
            id: UUID(),
            date: olderDate,
            durationSeconds: 900,
            workoutName: "Morning, \"Core\"\nSession",
            items: [
                SessionItemSnapshot(
                    order: 1,
                    exerciseName: "Custom \"Band\" Press",
                    plannedSets: 2,
                    plannedReps: 10,
                    setReps: [10, 8],
                    weightKg: 10,
                    setWeightsKg: [0, 10]
                ),
                SessionItemSnapshot(
                    order: 0,
                    exerciseName: knownExercise,
                    plannedSets: 1,
                    plannedReps: 12,
                    setReps: [12],
                    weightKg: 20,
                    setWeightsKg: nil
                )
            ]
        )
        let newer = SessionSnapshot(
            id: UUID(),
            date: newerDate,
            durationSeconds: 1200,
            workoutName: "Upper",
            items: [
                SessionItemSnapshot(
                    order: 0,
                    exerciseName: knownExercise,
                    plannedSets: 1,
                    plannedReps: 15,
                    setReps: [15],
                    weightKg: nil,
                    setWeightsKg: nil
                )
            ]
        )

        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let ukLocale = Locale(identifier: "uk")
        let data = try exporter.export(
            sessions: [older, newer],
            weightUnit: .pounds,
            locale: ukLocale,
            timeZone: utc
        )
        #expect(data.starts(with: [0xEF, 0xBB, 0xBF]))
        let body = try #require(String(data: data.dropFirst(3), encoding: .utf8))
        #expect(body.contains("\r\n"))
        let expectedNewerDate = newerDate.formatted(Date.ISO8601FormatStyle(timeZone: utc))
        let expectedOlderDate = olderDate.formatted(Date.ISO8601FormatStyle(timeZone: utc))
        let localizedName = CatalogLocalization.exercise(knownExercise, locale: ukLocale)
        let expected20KgInLb = WeightUnit.pounds.value(fromKilograms: 20)
            .formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
        let expected10KgInLb = WeightUnit.pounds.value(fromKilograms: 10)
            .formatted(.number.precision(.fractionLength(0...2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))

        let expected = [
            "date,workout,duration_seconds,exercise,set,reps,weight,weight_unit",
            "\(expectedNewerDate),Upper,1200,\(localizedName),1,15,,",
            "\(expectedOlderDate),\"Morning, \"\"Core\"\"\nSession\",900,\(localizedName),1,12,\(expected20KgInLb),lb",
            "\(expectedOlderDate),\"Morning, \"\"Core\"\"\nSession\",900,\"Custom \"\"Band\"\" Press\",1,10,,",
            "\(expectedOlderDate),\"Morning, \"\"Core\"\"\nSession\",900,\"Custom \"\"Band\"\" Press\",2,8,\(expected10KgInLb),lb"
        ].joined(separator: "\r\n")

        #expect(body == expected)
    }

    private func knownCatalogExerciseKey() -> String {
        #if ONLYWEIGHTS
        "Bench Press"
        #else
        "Standard Push-Ups"
        #endif
    }
}
