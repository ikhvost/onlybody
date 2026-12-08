import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

@MainActor
struct ExerciseTechniqueCatalogTests {
    @Test func everyBundledExerciseHasTwoOrThreeLocalizedTips() throws {
        let exercises = try TestCatalogCache.exercises()
        #expect(!exercises.isEmpty)

        let english = Locale(identifier: "en")
        let ukrainian = Locale(identifier: "uk")
        let languages = ["en", "uk", "pl", "de", "fr", "es", "ja", "pt-BR", "zh-Hant", "sv", "nl"]

        for exercise in exercises {
            let tips = ExerciseTechniqueCatalog.tips(for: exercise.name)
            #expect((2...3).contains(tips.count), "Expected 2-3 tips for \(exercise.name)")

            for tip in tips {
                for language in languages {
                    let resolved = Locale(identifier: language).string(tip)
                    #expect(!resolved.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    #expect(!resolved.hasPrefix("technique"), "Unresolved localization key \(resolved)")
                }
                #expect(ukrainian.string(tip) != english.string(tip))
            }
        }
    }

    @Test func unknownCustomExerciseReturnsNoTips() {
        #expect(ExerciseTechniqueCatalog.tips(for: "My Custom Move").isEmpty)
    }
}
