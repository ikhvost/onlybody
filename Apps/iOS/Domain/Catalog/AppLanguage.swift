import Foundation

/// The app follows the device language until the user chooses a supported translation.
nonisolated enum AppLanguage: String, CaseIterable, Sendable, Codable {
    case system
    case english = "en"
    case ukrainian = "uk"
    case polish = "pl"
    case german = "de"
    case french = "fr"
    case spanish = "es"
    case japanese = "ja"
    case portugueseBrazil = "pt-BR"
    case traditionalChinese = "zh-Hant"
    case swedish = "sv"
    case dutch = "nl"

    var locale: Locale? {
        self == .system ? nil : Locale(identifier: rawValue)
    }

    var resolvedLocale: Locale { locale ?? .autoupdatingCurrent }

    func title(locale: Locale) -> String {
        Self.nativeTitles[self] ?? locale.string(.uiSystemDefaultLanguage)
    }

    private static let nativeTitles: [Self: String] = [
        .english: "English",
        .ukrainian: "Українська",
        .polish: "Polski",
        .german: "Deutsch",
        .french: "Français",
        .spanish: "Español",
        .japanese: "日本語",
        .portugueseBrazil: "Português (Brasil)",
        .traditionalChinese: "繁體中文",
        .swedish: "Svenska",
        .dutch: "Nederlands"
    ]
}
