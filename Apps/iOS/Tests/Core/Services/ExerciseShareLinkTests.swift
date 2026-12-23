import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct ExerciseShareLinkTests {
    @Test func slugNormalizesHyphensSpacesPunctuationAndDigits() {
        #expect(ExerciseShareLink.slug(for: "Bulgarian Split Squats") == "bulgarian-split-squats")
        #expect(ExerciseShareLink.slug(for: "45-Degree Back Extension") == "45-degree-back-extension")
        #expect(ExerciseShareLink.slug(for: "  Pull-Ups / Chin-Ups!  ") == "pull-ups-chin-ups")
        #expect(ExerciseShareLink.slug(for: "EZ-Bar Curl (Seated)") == "ez-bar-curl-seated")
        #expect(ExerciseShareLink.slug(for: "!!!") == "")
    }

    @Test func urlBuildsBrandSpecificPathsAndRejectsNonCatalogExercises() {
        let catalog: Set<String> = ["Bulgarian Split Squats", "Ab Wheel Rollout"]
        #expect(
            ExerciseShareLink.url(for: "Bulgarian Split Squats", brand: .onlyBody, catalogNames: catalog)?.absoluteString
                == "https://onlybody.app/ob/e/bulgarian-split-squats"
        )
        #expect(
            ExerciseShareLink.url(for: "Ab Wheel Rollout", brand: .onlyWeights, catalogNames: catalog)?.absoluteString
                == "https://onlybody.app/ow/e/ab-wheel-rollout"
        )
        #expect(ExerciseShareLink.url(for: "Custom User Movement", brand: .onlyBody, catalogNames: catalog) == nil)
    }

    @Test func parserAcceptsValidURLsAndNormalizesCase() throws {
        let bodyURL = try #require(URL(string: "https://onlybody.app/ob/e/bulgarian-split-squats"))
        let upperURL = try #require(URL(string: "https://ONLYBODY.APP/OB/E/Bulgarian-Split-Squats"))
        let weightsURL = try #require(URL(string: "https://onlybody.app/ow/e/ab-wheel-rollout"))

        #expect(ExerciseShareLink.exerciseSlug(from: bodyURL, brand: .onlyBody) == "bulgarian-split-squats")
        #expect(ExerciseShareLink.exerciseSlug(from: upperURL, brand: .onlyBody) == "bulgarian-split-squats")
        #expect(ExerciseShareLink.exerciseSlug(from: weightsURL, brand: .onlyWeights) == "ab-wheel-rollout")
    }

    @Test(arguments: [
        "https://onlybody.app/ow/e/bulgarian-split-squats",
        "https://other.example/ob/e/bulgarian-split-squats",
        "http://onlybody.app/ob/e/bulgarian-split-squats",
        "https://onlybody.app/ob/e/",
        "https://onlybody.app/ob/e/push-ups/extra",
        "https://onlybody.app/ob/w/push-ups",
        "https://onlybody.app/ob/e/-push-ups",
        "https://onlybody.app/ob/e/push-ups-",
        "https://onlybody.app/ob/e/push--ups",
        "https://onlybody.app/ob/e/push_ups"
    ])
    func parserRejectsInvalidOrForeignURLs(raw: String) throws {
        let url = try #require(URL(string: raw))
        #expect(ExerciseShareLink.exerciseSlug(from: url, brand: .onlyBody) == nil)
    }

    @Test func matchFindsExerciseBySlug() {
        let squats = ExerciseSnapshot(name: "Bulgarian Split Squats", primaryMuscle: "Quads")
        let pushUps = ExerciseSnapshot(name: "Standard Push-Ups", primaryMuscle: "Chest")
        #expect(ExerciseShareLink.match(slug: "bulgarian-split-squats", in: [pushUps, squats]) == squats)
        #expect(ExerciseShareLink.match(slug: "missing-exercise", in: [pushUps, squats]) == nil)
    }

    @Test func allCatalogKeysProduceUniqueRoundTripLinks() throws {
        #if ONLYWEIGHTS
        let brand: ProductBrand = .onlyWeights
        #else
        let brand: ProductBrand = .onlyBody
        #endif
        let names = Array(ExerciseLocalizationCatalog.resources.keys)
        var seenSlugs: Set<String> = []
        for name in names {
            let slug = ExerciseShareLink.slug(for: name)
            #expect(!slug.isEmpty, "Empty slug for \(name)")
            #expect(seenSlugs.insert(slug).inserted, "Duplicate slug \(slug) for \(name)")
            let link = try #require(ExerciseShareLink.url(for: name, brand: brand))
            #expect(ExerciseShareLink.exerciseSlug(from: link, brand: brand) == slug)
        }
    }
}
