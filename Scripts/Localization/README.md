# Localization

Languages: English (source/fallback), Ukrainian, Polish, German, French, Spanish, Japanese,
Portuguese (Brazil), Traditional Chinese, Swedish, and Dutch (frozen at these 11 languages until
App Store Connect demand justifies adding another).
Strings are split into focused String Catalog tables:

- `Apps/iOS/Sources/Localizable.xcstrings` — hand-authored UI, Smart Workout, and starter-program copy (shared across iOS, Watch, and Live Activity).
- `Apps/iOS/Sources/Domain/Catalog/CatalogLabels.xcstrings` — shared muscle, equipment, region, and weekday labels referenced by `CatalogLocalization`.
- `Apps/iOS/Products/<Product>/Resources/ExerciseCatalog.xcstrings` — per-product exercise names referenced by `ExerciseLocalizationCatalog`.
- `Apps/iOS/Products/<Product>/Resources/ExerciseTechnique.xcstrings` — per-product offline technique cues generated from `Scripts/ExerciseTechnique/tips.json`.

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

## Adding keys, CLI helper, and validating

When adding a catalog exercise or equipment label, add a stable resource key,
all 11 translations, and its entry in the product `ExerciseLocalizationCatalog` +
`ExerciseCatalog.xcstrings` (for exercises) or shared `CatalogLocalization` +
`CatalogLabels.xcstrings` (for equipment/muscle labels). New catalog
exercises also require 2–3 technique cues in `Scripts/ExerciseTechnique/tips.json`
followed by `python3 Scripts/ExerciseTechnique/generate.py` (which writes each
product's `ExerciseTechnique.xcstrings` and `ExerciseTechniqueCatalog.swift`).

Use `Scripts/Localization/manage.py` for targeted key edits without manually editing large JSON files:

```bash
python3 Scripts/Localization/manage.py get uiDone
python3 Scripts/Localization/manage.py upsert uiExample --catalog localizable --json translations.json
python3 Scripts/Localization/manage.py remove uiObsolete
python3 Scripts/Localization/manage.py unused
```

- Static validation: `python3 Scripts/Validation/check-localizations.py` (includes unused UI key check)
- Focused tests: `LocalizationTests`, `LibraryViewModelTests`, `ExerciseHistoryViewModelTests`
- UI smoke checks: `LocalizationSmokeTests` and `LanguageSettingsTests`
- Store screenshots: use the opt-in `Visual` test plan (`StoreScreenshotTests`). QA
  screenshots are verification evidence, not final Store art.

`Scripts/Localization/Reviews/` is a local, gitignored archive containing the
historical 2026-10-31 editorial audit (`audit.json` and summary notes); it is an
editorial review rather than native-speaker certification.
