import Foundation
import Testing
#if ONLYWEIGHTS
@testable import onlyweights
#else
@testable import onlybody
#endif

struct AppLanguageTests {
    @Test func everyTranslationHasAUniqueNativeTitle() {
        let english = Locale(identifier: "en")
        let systemTitle = AppLanguage.system.title(locale: english)
        let translations = AppLanguage.allCases.filter { $0 != .system }
        let titles = translations.map { $0.title(locale: english) }

        for (language, title) in zip(translations, titles) {
            #expect(title != systemTitle, "Missing native title for \(language.rawValue)")
            #expect(language.title(locale: Locale(identifier: "ja")) == title, "Native title must not depend on the UI locale")
        }
        #expect(Set(titles).count == titles.count)
    }

    @Test func everyTranslationResolvesToABundledLocalization() {
        let bundled = Set(Bundle.main.localizations)
        for language in AppLanguage.allCases where language != .system {
            #expect(bundled.contains(language.rawValue), "\(language.rawValue) is not bundled")
        }
    }
}
