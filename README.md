# OnlyBody & OnlyWeights

Two iOS apps sharing SwiftUI and SwiftData code, with independent on-device stores and no third-party app dependencies.
The repository folder is `onlybody`; `Apps/iOS` contains both iOS products. `Website`, `Scripts` and `Assets` are siblings of `Apps` at the repository root.

## Development

Open `Apps/iOS/Apps.xcodeproj` and select `onlybody` or `onlyweights`.
Use Xcode 27.1 / Swift 6.4, iOS 26.0+, and SwiftLint 0.65.1 (`brew install swiftlint`).
Coding, architecture, navigation and testing rules live in [AGENTS.md](AGENTS.md).

| Location | Purpose |
| --- | --- |
| `Apps/iOS/Sources/` | Shared app, domain, persistence, features and design system |
| `Apps/iOS/Products/{OnlyBody,OnlyWeights}/` | Product catalogs, seed stores and branding |
| `Apps/iOS/Configuration/` | Shared build settings and product identities |
| `Apps/iOS/Tests/`, `Apps/iOS/ProductTests/` | Shared and product-specific Swift Testing suites |
| `Apps/iOS/UITests/` | Shared functional UI tests and opt-in visual captures |
| `Apps/iOS/Configuration/TestPlans/` | Functional (default) and Visual plans for each scheme |
| `Website/dist/` | Static website, Privacy Policy and Terms |

Bundle IDs: `ikhvost.onlybody` and `ikhvost.onlyweights`. Both apps use `Documents/default.store` in separate sandboxes. Preserve existing model identities and user stores.

## Smart Selection

Smart starts with muscle groups, followed by duration, equipment and injury-region restrictions. It accepts one preset (`Full Body`, `Upper`, or `Lower`) or up to three individual muscle groups. The generated daily list opens in the same editor as a manual workout, with guides, adding/removing exercises, unrestricted replacement, ordering and editable sets, reps and rest.

Automatic selection respects equipment, injury regions and legacy load restrictions. Coverage uses primary muscles. Sets range from 2–3; defaults are 3 × 10 with 90 seconds rest for main exercises and 2 × 12 with 60 seconds rest for accessories. There is no difficulty setting or permanent exercise exclusion. The generator still aims for the requested duration and retains its daily variation and main-exercise anchors.

Manual edits apply only to the reviewed day. Any nonempty list with valid numbers can be saved or started, regardless of duration, original targets, equipment or injury restrictions. No short-plan confirmation is required and the editor never trims the list. Opening or editing does not write; Save/Start commits the workout and daily payload atomically. An open editor retains its day across midnight; a fresh opening resolves the new local day. Active sessions use a detached reviewed snapshot.

The SwiftData schema and existing stores remain unchanged. Exercise catalogs have no difficulty ratings. Smart configuration retains its legacy `level` JSON string privately for compatibility with stored settings and older app versions; it is not exposed as a selection parameter. Legacy excluded-exercise and acceptance fields also remain for payload compatibility. Cached lists, schedule, history and restriction settings remain available.

## Active workout recovery

Both apps keep an atomic, versioned `active-workout.json` beside their independent stores. It records the detached workout, edited and completed sets, history defaults, current exercise, start time and absolute rest deadline after session changes. Launch automatically restores the unfinished session, including when its original template has changed. Background time counts toward elapsed time; expired rest does not restart. Finishing retains a recovery checkpoint until history is saved, with a stable session ID for safe retries; explicit discard removes the checkpoint before closing. The SwiftData schema is unchanged, and previews never open recovery files.

Live Activities show elapsed workout time in the Dynamic Island and on the Lock Screen, with rest countdowns in the expanded card. Relaunch reconnects to the existing activity. Availability and lifetime remain controlled by iOS and the user's Live Activities setting; the session remains recoverable after the system removes its activity.

## Validation

Run from the repository root:

```sh
python3 Scripts/Validation/check-boundaries.py
python3 Scripts/Validation/check-catalogs.py
DESTINATION='platform=iOS Simulator,name=iPhone 17 Pro' Scripts/validate.sh quick
DESTINATION='platform=iOS Simulator,name=iPhone 17 Pro' Scripts/validate.sh full
```

Choose validation by the change:

| Change | Verification |
| --- | --- |
| Documentation only | Inspect the diff; no app build or tests |
| Validation script only | Check shell syntax, run workflow and affected validator tests; use real Xcode commands only for unresolved concerns |
| Local visual change with no behavior, navigation, accessibility semantics or data changes | Build affected product(s), run SwiftLint and inspect the affected screen in a preview or focused simulator capture |
| ViewModel, service or repository logic | `quick`; add relevant functional UI journeys for interaction or navigation changes |
| New exercises within the existing schema and stable catalog keys | Regenerate metadata and the affected seed, then `quick`; complete the video checklist for added demonstrations |
| Existing catalog key renames/removals, persistence/schema, product identity/build configuration, broad architecture change or release preparation | `full` |

Both modes run lint, validator/workflow regression tests and catalog/boundary/localization checks for both products. `quick` (the default with no argument) runs unit/integration tests for both products. `full` includes all `quick` checks and adds functional UI tests, Release simulator builds, bundle isolation checks and temporary seed generation. Tests use the Functional plan; visual screenshot sets remain opt-in. `full` is used for higher-risk changes as well as release preparation; it does not create a distribution archive by itself.

Builds reuse the gitignored `DerivedData/Validation` directory across both modes, including the StoreGenerator build cache. Override with `VALIDATION_DERIVED_DATA` (an absolute path) when isolation is needed. Each run still writes separate result bundles and generated test stores to a new `/tmp/apps-validation-*` directory; override with `VALIDATION_OUTPUT`, using a new path for each test run. Select another Xcode with `DEVELOPER_DIR` if needed. Reusing the cache avoids unnecessary compilation; it does not skip the selected tests.

Choose one sufficient scope before starting. When `full` is planned, do not also run `quick` for the same source state. Run builds, validation and visual tests using the same cache sequentially. Do not clean the cache or use a fresh DerivedData directory for routine checks. Expand verification only for a new change or unresolved failure. Report completed checks accurately; an interrupted full run does not count as a pass.

For a small visual adjustment, run these commands for each affected product (`onlybody` and `onlyweights` for shared views), then inspect the affected screen:

```sh
swiftlint lint --strict --no-cache
xcodebuild build -project Apps/iOS/Apps.xcodeproj -scheme onlybody \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath "$PWD/DerivedData/Validation" CODE_SIGNING_ALLOWED=NO
```

There is no separate UI validation mode. Do not run all UI journeys or the entire visual matrix for every small visual adjustment.

Functional UI coverage includes the five workout journeys, language selection/search and control hit areas. Explicit screenshots are retained only for failed functional tests; Xcode's own diagnostics remain enabled. Use SwiftUI previews and the native screen matrix for view iteration.

### Focused functional checks

When a UI scenario fails, reproduce it in a small test before rerunning a long workout journey. For example, filter cancellation, equipment selection, application and clearing live in `LibraryFilterTests`; they do not require creating a workout first. Scroll options fully above fixed footers before tapping: element existence or `isHittable` alone does not prove that the intended control is unobscured.

```sh
xcodebuild test -project Apps/iOS/Apps.xcodeproj -scheme onlybody \
  -testPlan Functional -only-testing:onlybodyUITests/LibraryFilterTests \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -parallel-testing-enabled NO -derivedDataPath "$PWD/DerivedData/Validation" \
  -resultBundlePath /tmp/OnlyBody-LibraryFilters.xcresult
```

Use a new result path for each run; change both the scheme and test target for OnlyWeights. Test-only fixes require the affected scenarios, not a new full app validation. Preserve the five end-to-end journeys for both products. When adding focused UI coverage, avoid repeating unrelated creation, exercise-guide and navigation checks in setup; use isolated persisted fixtures where creation itself is not under test. Keep fast unit/integration coverage and use UI tests for behavior that requires the real interface, such as keyboard focus, hit areas, gestures and relaunch.

### Workout UI test fixtures

`WorkoutJourneyTests` configures a fresh UUID store in `setUp`, then launches once from each scenario. `launchApp()` starts with the catalog only. `launchWorkout(sets:restSeconds:includesSecondExercise:demonstration:)` requests a manual workout before launch; the Debug-only `UITestWorkoutFixture` inserts it atomically only when that isolated store is first created. Exercise names come from `JourneyProduct`, so both products use their real catalog entries. No sessions, preferences or active-workout checkpoints are seeded.

Relaunch opens the existing store without seeding again, even after the workout was deleted. Editing, finishing, history, keyboard/focus, gestures and recovery continue through the real UI and repositories. `testCreateSurvivesRelaunch` retains the full manual creation flow, picker-to-guide return, overview return and Smart creation. The other nine manual-workout scenarios use persisted setup; adding a second exercise in the scroll-position test is also setup. Picker additions remain covered by the edit journey, and library keyboard dismissal remains covered by navigation.

To verify changes to the shared launch helpers, run `WorkoutJourneyTests` for both schemes using the focused command above with `-only-testing:onlybodyUITests/WorkoutJourneyTests` (and the corresponding OnlyWeights target). Fixture safety tests are part of `quick`. Keep each run sequential on the shared build cache; compare XCTest scenario durations separately from build/install time.

Measured on 2026-11-14 with Xcode 27.1 and the iPhone 17 Pro / iOS 26.4 simulator:

| Same 16 `WorkoutJourneyTests` scenarios per product | Previous successful runs | After persisted setup |
| --- | ---: | ---: |
| OnlyBody | 19m 05s | 14m 01s |
| OnlyWeights | 18m 56s | 14m 12s |
| Both products | 38m 01s | 28m 13s |

All 32 scenarios passed, alongside `quick` for both products. These are sums of XCTest case durations, including scenario setup and teardown but excluding build/install overhead and other UI suites. The baseline uses the latest retained successful result for each case, rather than a simultaneous benchmark; normal simulator variation applies. This run saved about 9m 48s (26%) and reported no animation-completion timeouts. It does not establish that the simulator can never stall.

### Optional screenshots

Both schemes default to **Functional** in Xcode. Choose **Visual** only to create requested images. The existing store, release and design capture suites remain available; select just the suite you need. For example:

```sh
xcodebuild test -project Apps/iOS/Apps.xcodeproj -scheme onlybody \
  -testPlan Visual -only-testing:onlybodyUITests/StoreScreenshotTests \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -parallel-testing-enabled NO -resultBundlePath /tmp/OnlyBody-StoreScreenshots.xcresult
```

Use a new result path for each run. For OnlyWeights, change the scheme to `onlyweights` and test target to `onlyweightsUITests`. Select `NativeDesignReviewTests` for the screen matrix or `ReleasePreparationTests` for the existing release capture flow. Export store images with `Scripts/Release/export-screenshots.py`. Ordinary validation and archive preparation never select Visual; screenshots required by a specific media review or publication task remain a separate workflow.

### Catalog compatibility

Canonical exercise names are persisted lookup keys. `Scripts/StoreGenerator/CatalogKeys.json` is an append-only registry for each product: explicitly register new names, and never remove or rename an existing key during routine catalog editing. Generators do not update this registry. Renaming or retiring a canonical key requires a separate compatibility plan; change display wording through translations instead.

Each product supplies its own `ExerciseLocalizationCatalog` table. The shared `CatalogLocalization.exercise(_:locale:)` API and `Localizable.xcstrings` remain shared, as do muscle/equipment labels. Product names and compile-time flags belong at the composition boundary, not inside feature or domain logic.

## Release archives

Use the release script from the repository root for either product:

```sh
DESTINATION='platform=iOS Simulator,name=iPhone 17 Pro' \
  Scripts/Release/prepare.sh onlybody 1.2.0 42
DESTINATION='platform=iOS Simulator,name=iPhone 17 Pro' \
  Scripts/Release/prepare.sh onlyweights 1.2.0 42
```

Arguments are the scheme, three-component marketing version and positive integer build number (1–9999). Choose a new build number for each upload. The script requires the exact Xcode in `.xcode-version`, SwiftLint and an installed simulator. It always runs `Scripts/validate.sh full` for both products before archiving the selected app for iPhone. Version overrides apply only to the archive; tracked configuration and bundled seed stores are not rewritten.

If Xcode cannot resolve the simulator by name, use `DESTINATION='platform=iOS Simulator,id=<simulator UUID>'`. Find available destinations with `xcodebuild -showdestinations -project Apps/iOS/Apps.xcodeproj -scheme onlybody`; use the simulator ID, not a physical device ID.

Signing uses the project's automatic signing and configured team. Install the required signing identity and provisioning profile in advance, or set `ALLOW_PROVISIONING_UPDATES=1` to let Xcode manage provisioning using an authenticated Xcode account. An archive may use a development signing identity; App Store distribution signing happens during export/distribution in Organizer.

Artifacts are retained in a unique gitignored `Release/<product>-<version>-<build>-*` directory: validation results, logs, build provenance, `Archive.xcresult` and `<product>.xcarchive`. Set `RELEASE_OUTPUT` to a new directory to choose another location; existing directories are rejected. A `PREPARED` marker is written only after validation, archive metadata checks and signature verification succeed. Failed runs retain their diagnostics without this marker.

Open the archive in Xcode Organizer to distribute it. This script does not export an IPA, upload to Apple or submit for review. Automated success does not complete the [manual YouTube release checklist](Scripts/ExerciseMedia/CHECKLIST.md), physical-device playback review or App Store metadata preparation.

## Maintenance

- [Version and build history](CHANGELOG.md)
- [Marketing copy, artwork templates and localization](Assets/Marketing/README.md)
- [Catalog and seed generation](Scripts/StoreGenerator/README.md)
- [YouTube catalogs and review status](Scripts/ExerciseMedia/README.md) · [mandatory review checklist](Scripts/ExerciseMedia/CHECKLIST.md)
- [Muscle artwork and classification](Scripts/MuscleDiagrams/README.md)
- [App icons and launch assets](Scripts/AppIcon/README.md)
- [Website editing, assets and deployment](Website/README.md)
