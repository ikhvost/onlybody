import Foundation

/// The app follows the device language until the user chooses a supported translation.
nonisolated enum AppLanguage: String, CaseIterable, Sendable, Codable {
    case system
    case english = "en"
    case ukrainian = "uk"
    case polish = "pl"
    case german = "de"
    case french = "fr"

    var locale: Locale? {
        self == .system ? nil : Locale(identifier: rawValue)
    }

    var resolvedLocale: Locale { locale ?? .autoupdatingCurrent }

    func title(locale: Locale) -> String {
        switch self {
        case .system: locale.string(.uiSystemDefaultLanguage)
        case .english: "English"
        case .ukrainian: "Українська"
        case .polish: "Polski"
        case .german: "Deutsch"
        case .french: "Français"
        }
    }
}
