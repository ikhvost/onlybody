# Localization

Languages: English (source/fallback), Ukrainian, Polish, German, French, Spanish, Japanese,
Portuguese (Brazil), Traditional Chinese, Swedish, and Dutch.
Both targets compile the shared `Apps/iOS/Sources/Localizable.xcstrings` catalog.
**Settings → General → Language** lets each app follow iOS (the default) or use one
of the 11 translations immediately. Each app stores its choice locally.

## Authoring rules

- Edit translations in Xcode's String Catalog editor. Keep symbolic keys stable.
- Use generated symbols with `Text(.uiKey)`. When a caller needs a `String`, use
  `locale.string(.uiKey)` with the locale from the SwiftUI environment or composition.
- Parameterized sentences use generated functions and positional format arguments.
- Count summaries use explicit labels (for example, `"Reps: 12"`) to avoid incorrect
  plural endings. Calendar labels follow the app language. Weight entry and
  formatting use the device's regional settings.

## Catalog keys and lookup

`ExerciseSnapshot.name`, muscle/equipment identifiers, stored weekday codes,
video/muscle catalog keys, and session `exerciseName` remain canonical English.
Each product's `Catalog/ExerciseLocalizationCatalog.swift` maps its canonical
exercise keys to the shared string resources, while shared `CatalogLocalization`
retains muscle/equipment/day labels and delegates exercise names to the selected
product table. Unknown or custom names pass through unchanged. Never replace seed
names with translated text or use translated names for history queries or video lookups.

Search accepts translated and canonical exercise names. User-entered workout
names are preserved. Video audio, author/channel names, and externally hosted
policy pages are not translated by this app localization.

## Adding keys and validating

When adding a catalog exercise or equipment label, add a stable resource key,
all 11 translations, and its entry in the product `ExerciseLocalizationCatalog`
(for exercises) or shared `CatalogLocalization` (for equipment labels). New catalog
exercises also require 2–3 technique cues in `Scripts/ExerciseTechnique/tips.json`
followed by `python3 Scripts/ExerciseTechnique/generate.py`.

- Static validation: `python3 Scripts/Validation/check-localizations.py`
- Focused tests: `LocalizationTests`, `LibraryViewModelTests`, `ExerciseHistoryViewModelTests`
- UI smoke checks: `LocalizationSmokeTests` and `LanguageSettingsTests`
- Store screenshots: use the opt-in `Visual` test plan (`StoreScreenshotTests`). QA
  screenshots are verification evidence, not final Store art.

`Scripts/Localization/Reviews/` is a local, gitignored archive containing the
historical 2026-10-31 editorial audit (`audit.json` and summary notes); it is an
editorial review rather than native-speaker certification.
