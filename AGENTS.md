# AGENTS.md — OnlyBody and OnlyWeights

## Project Overview

Two iOS apps sharing one source tree: OnlyBody for bodyweight training and OnlyWeights for gym training. Single user, on-device data in independent app sandboxes, no CloudKit. Architecture must support frequent change with loose coupling and high cohesion.

## Target & Role

- **iOS:** 26.0+ · **Swift:** 6.4 (Xcode 27.2), Swift 6 language mode, strict concurrency
- **Frameworks:** SwiftUI + SwiftData (on-device only) · **No third-party dependencies**
- **Role:** Senior iOS Engineer specializing in SwiftUI and SwiftData. Interactions and accessibility must follow Apple's HIG; visuals use the custom design system in `Theme.swift`.

## Backlog

Keep completed (`[x]`) tasks at the beginning of `BACKLOG.md` and unfinished (`[ ]`) tasks at the end. When marking a task complete, move it to the end of the completed group, before all unfinished tasks.

## Git Worktrees

Use isolated Git worktrees inside `.worktrees/` (gitignored) for feature work and bugfixes that could interfere with parallel development of other features:

- **When to create:** Before making the first file edit for a new feature, bugfix, refactor, or experiment that touches app code, assets, or shared configuration in a way that could conflict with parallel feature work, create a worktree branched from `main` (or the explicitly requested base branch):
  `git worktree add -b <type>/<slug> .worktrees/<slug> main` (e.g. `feat/timer-haptics`, `fix/streak-reset`, `refactor/workout-store`).
- **When to skip (work directly on `main`):**
  - Read-only conversations (questions, research, code reviews).
  - Releases (`App.xcconfig` version/build bumps, `CHANGELOG.md`, `Scripts/Release/prepare.sh`, archiving, tagging) — run directly on `main` so archives land in the main `Release/` folder, `DerivedData/ReleaseArchive` is reused, and tags point to `main`.
  - Small standalone housekeeping edits that do not affect parallel feature development (e.g. docs, `BACKLOG.md`, or `AGENTS.md` tweaks), unless the user asks for a worktree.
  - Sessions already inside an existing worktree (never nest `.worktrees/` inside another worktree).
  - Keep branches per-task only — never create product-specific (`onlybody` / `onlyweights`) branches.
- **During implementation:** Perform all edits, builds, lints, tests, and commits inside `.worktrees/<slug>` rather than modifying the main working tree directly.
- **Finishing & cleanup:** Once implementation and verification pass, commit all intended changes on the worktree branch and summarize the result. **Ask the user for confirmation before merging and removing the worktree** (unless the user already asked to finish and clean up automatically). After confirmation:
  1. From the main repository root (never from inside the worktree directory), ensure `main` is clean and checked out (`git checkout main`), then merge the branch into `main` (`git merge --ff-only <branch>` when possible, otherwise `git merge <branch>`). If conflicts occur, resolve and re-verify before removing the worktree.
  2. Delete the worktree and merged branch: `git worktree remove .worktrees/<slug>` and `git branch -d <branch>` (plus `git worktree prune` if needed).
  3. Verify with `git worktree list` and `git status` that the worktree is removed and `main` is clean.
- **Discarding work:** If the user asks to abandon the idea instead of merging, confirm first, then clean up with `git worktree remove --force .worktrees/<slug>` and `git branch -D <branch>`.

## Code Philosophy

- **Readable over clever.** Prefer obvious names and explicit control flow over compact or indirect expressions.
- **Easy to change.** Favour small, focused types; flat, deletable code beats deep hierarchies.
- **No premature abstraction.** Introduce a protocol or shared type only when a second concrete use already exists (like the protocol / preview / mock repository triad).
- **One type, one file.** Never nest types or accumulate unrelated helpers in one file.

---

## Architecture

```
View ──reads──> ViewModel (@Observable @MainActor) ──calls──> Repository (protocol) ──impl──> SwiftDataRepository
```

### Loose Coupling Rules

- **Views** depend only on their ViewModel — never access repositories or services directly. No `@Query`, no `ModelContext`, no SwiftData imports.
- **ViewModels** depend on repository *protocols* — never concrete SwiftData types.
- **Repositories** — protocols (`ExerciseRepository`, `WorkoutRepository`, `SessionRepository`, `SmartDailyVariantRepository`, `ActiveWorkoutRepository`) with `SwiftData*` / file implementations. Contracts expose only detached snapshots. Save entire workout aggregates atomically; do not introduce a separate `deleteItems` write.
- **Services** — prefer pure structs (`SmartSelectionGenerator`, `SmartWorkoutGenerator`, `StreakCalculator`); use `@MainActor @Observable final class` only for persistent mutable state across renders (`RestTimer`). No SwiftData imports.
- **Composition boundary** — `BodyweightApp.init()` instantiates concrete repositories and injects them into `AppComposition` as protocol types.
- **No ViewModel-to-ViewModel dependencies.** Pass data through navigation, not shared state.
- **Theme.swift** is the only cross-cutting dependency for views — everything else is injected.

### Preview Repositories

`Shared/Preview/` contains `#if DEBUG`-gated structs (`PreviewWorkoutRepository`, `PreviewExerciseRepository`, `PreviewSessionRepository`, `PreviewSmartDailyVariantRepository`, `PreviewActiveWorkoutRepository`) implementing each repository protocol with fixed fixtures and no-op writes. Use these in `#Preview` blocks — never create a live `ModelContainer` in previews. `BodyweightApp` detects `XCODE_RUNNING_FOR_PREVIEWS` and injects preview repositories without opening or copying a store.

### Project Structure

Repo root is `onlybody`; `Apps/`, `Website/`, `Scripts/`, and `Assets/` are sibling directories; Xcode project is `Apps/iOS/Apps.xcodeproj`; source root is `Apps/iOS/Sources/` (filesystem-synchronized — new files need no project edits; new targets do).

- `App/`: composition root, `AppComposition`, `AppTabView`, and per-tab navigation roots.
- `Domain/{Models,Repositories,Services,Catalog}/`: detached `Sendable` snapshots, `@MainActor` async repository protocols, pure business logic, and shared domain constants. Never import SwiftData or SwiftUI in `Domain/Models/` or `Domain/Services/` (no SwiftUI in `Domain/`).
- `Core/Persistence/{Models,Mapping,Repositories}/`: SwiftData entities (preserve names/schema for store compatibility), snapshot mappers, and private-context repositories with autosave off and rollback.
- `Features/{Train,Log,Library,Settings}/`: screens, ViewModels, and feature-local components.
- `Core/{Notifications,LiveActivity,Audio,Preferences,Connectivity}/`: system adapters wired at the composition boundary.
- `Apps/iOS/WorkoutActivity/`: shared Live Activity extension UI.
- `Shared/{Theme,Icons,Components,Preview}/`: visual primitives, tokens, and preview repositories.
- `Apps/iOS/Products/{OnlyBody,OnlyWeights}/`: target-specific catalogs, equipment lists, seed SQLite, and brand assets. Shared source stays in `Apps/iOS/Sources/`.
- `Apps/iOS/Configuration/`: shared `App.xcconfig`, product settings, and `TestPlans/` (`Functional` default; `Visual` opt-in).
- `Apps/iOS/{Tests,ProductTests,UITests}/`: Swift Testing unit/integration suites (`Tests/`, `ProductTests/`) and XCTest UI automation (`UITests/`).

---

## Theme & Navigation

- **Theme (`Shared/Theme/Theme.swift`)** is the single source of truth for colors, fonts, and spacing. Never hardcode color literals, font sizes, or un-tokenized `.padding()` in views. Key tokens: `Theme.accent` (`#E8A23A`), `accentDim`, `accentDark`, `bg`, `surface`, `surface2`, `text`, `text2`, `text3`, `border`, `border2`, `danger`, `iconDim`, `fontSans(_:_:)`, `fontMono(_:_:)`, `horizontalPadding` (20), `cornerRadius` (24), `chipCornerRadius` (12).
- **Navigation:** `AppTabView` owns `selectedTab` (`enum AppTab: Hashable { case train, log, library }`) and renders the system Liquid Glass `TabView(selection:)` with `Tab` API. No custom horizontal tab swipe.
- Each tab owns its `NavigationStack` with `navigationDestination(for:)` (never `NavigationLink`), hiding the tab bar via toolbar visibility on pushed routes (no minimize on scroll).
- `ActiveWorkoutView` is presented via `fullScreenCover`.

---

## Swift & SwiftUI Rules

- `@Observable` classes must be `@MainActor`. Never use `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`, `@EnvironmentObject`.
- Strict concurrency — use `async/await` and `Task.sleep(for:)`, never `DispatchQueue.main.async()` or `Task.sleep(nanoseconds:)`.
- Modern Swift/Foundation: `replacing(_:with:)`, `localizedStandardContains()`, `URL.documentsDirectory`, `appending(path:)`, `Text(value, format:)`, `.formatted(date:time:)`, static member lookup (`.circle`, `.borderedProminent`). No C-style formatting, legacy `DateFormatter`, or force unwraps / force `try` unless unrecoverable.
- SwiftUI: `foregroundStyle()` over `foregroundColor()`; `clipShape(.rect(cornerRadius:))` over `cornerRadius()`; two-parameter `onChange()`; `Button` over `onTapGesture()` (unless tap location is needed); no `UIScreen.main.bounds`, `AnyView`, `GeometryReader` (prefer `containerRelativeFrame()` / `visualEffect()`), or UIKit colors; no view breakup via computed properties (create new `View` structs); `ImageRenderer` over `UIGraphicsImageRenderer`; `ForEach(x.enumerated(), id: \.element.id)`; `.scrollIndicators(.hidden)`; `ScrollPosition` / `defaultScrollAnchor` over `ScrollViewReader`.
- **Typography & spacing:** Always use `Theme.fontSans` / `Theme.fontMono` (not Dynamic Type `.title`/`.body`) and `Theme` padding constants.
- **Icons:** Prefer `Canvas`-based `View` structs in `Shared/Icons/` (one file per icon using `AppIcons.viewport` = 24 and `AppIcons.stroke`). SF Symbols are permitted for the system tab bar; any `Button` with an SF Symbol must include text.

## SwiftData Rules

- **App Store data safety:** Before any schema or database change that could cause data loss, corruption, or compatibility issues, explain the risks and migration/verification plan to the owner and get explicit approval first.
- On-device only (`@Attribute(.unique)` is safe). All model properties must have defaults or be optional. Relationships must be optional when related objects may be deleted independently.
- Use `@Relationship(deleteRule: .cascade)` when parent owns children (`Workout.items`, `Session.items`) and `.nullify` for independent cross-references.
- **Seed data:** Shipped as pre-populated SQLite in `Apps/iOS/Products/<Product>/Resources/SeedStore/default.store` (WAL/SHM sidecars excluded from bundles). Regenerate catalogs and seeds after exercise changes with `Scripts/StoreGenerator/regenerate.sh [OnlyBody|OnlyWeights|all]`.

## Product & Catalog Rules

- Shared schemes `onlybody` and `onlyweights` (Bundle IDs `ikhvost.onlybody` and `ikhvost.onlyweights`). Never create product Git branches or duplicate feature screens.
- Authoring inputs: `Scripts/StoreGenerator/SeedData.json` + `Scripts/ExerciseMedia/catalog.json` (OnlyBody) and `Scripts/StoreGenerator/OnlyWeights/SeedData.json` + `Scripts/ExerciseMedia/onlyweights.json` (OnlyWeights).
- Technique cues are authored in `Scripts/ExerciseTechnique/tips.json`; run `python3 Scripts/ExerciseTechnique/generate.py` after adding exercises to regenerate each product's `ExerciseTechniqueCatalog.swift` and `ExerciseTechnique.xcstrings`.
- Canonical exercise names are append-only persisted keys in `Scripts/StoreGenerator/CatalogKeys.json` — never rename/remove keys without a compatibility plan; change display wording via each product's `ExerciseCatalog.xcstrings` / `ExerciseLocalizationCatalog` (muscle/equipment/weekday labels live in `CatalogLabels.xcstrings`). Use `Scripts/Localization/manage.py` for targeted key edits.
- Product compilation conditions in shared app sources are permitted only in `App/AppConfiguration.swift` and `Shared/Preview/NativeDesignReviewFixture.swift`.
- Generate app icons with `bash Scripts/AppIcon/generate.sh OnlyBody` or `OnlyWeights`.

## Release & Mandatory YouTube Review

- **YouTube review:** Before adding or replacing any video, modifying video metadata/offsets, changing the player, or preparing a release, read and follow [Scripts/ExerciseMedia/CHECKLIST.md](Scripts/ExerciseMedia/CHECKLIST.md) (see [Scripts/ExerciseMedia/README.md](Scripts/ExerciseMedia/README.md) for catalog schema and generation).
- Use only the official YouTube IFrame Player in `WKWebView` (`https://ikhvost.onlybody` / `https://ikhvost.onlyweights` Referer/origin, viewport >= 200×200 CSS px, preserved controls/branding/ads/author caption, recoverable error handling for 100/101/150/153, no stream extraction/offline downloads/paywalls). Run `YouTubeIntegrationTests` for both schemes after player changes.
- **Release archives:** Use `Scripts/Release/prepare.sh <onlybody|onlyweights|both> <version> <build>` with exact Xcode from `.xcode-version` and an installed `DESTINATION`. Before preparing a release (and when starting the next version cycle), update `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `Apps/iOS/Configuration/App.xcconfig` so Settings and local builds reflect the active version line. `prepare.sh` runs `Scripts/validate.sh full` once, creates signed device `.xcarchive` bundle(s) in gitignored `Release/`, and verifies bundle metadata/signatures. Never bypass validation or commit signing credentials. See [README.md](README.md) for full options and manual release checks.

## Testing & Linting

Optimize for fast iteration without sacrificing release quality: run the smallest targeted check during day-to-day work, and reserve multi-product / full E2E sweeps for broad changes or release prep (`Scripts/Release/prepare.sh` always enforces `Scripts/validate.sh full`).

| Change | Verification |
| --- | --- |
| Docs only | Inspect diff |
| Validation scripts only | `bash -n`, `test_validators.py`, `test_validation_workflow.py` |
| Local visual tweak (no behavior/a11y/data change) | `swiftlint lint --strict --no-cache`, incremental `xcodebuild build` on one simulator (`id=<SIM_ID>`) for one affected product |
| Focused ViewModel, service, or component fix | `swiftlint lint --strict --no-cache` + targeted unit test suite (`-only-testing:<product>Tests/<Suite>`) on **one** product (`onlybody`, or `onlyweights` for weight-specific logic); avoid re-running all unit tests across both products |
| UI changes affecting layout, navigation, controls, sheets, gestures, or accessibility | `swiftlint lint --strict --no-cache` + 1–2 focused UI tests (`-only-testing:`) on **one** affected product (skip duplicating shared-UI E2E tests across both schemes during iteration); run physical-iPhone VoiceOver checks before release or when explicitly requested |
| New exercises (existing schema/keys), shared persistence/repositories, or multi-module feature completion | `Scripts/validate.sh quick` (pass `[onlybody|onlyweights]` if product-only) |
| Catalog key renames/removals, schema, product identity/build config, broad architecture, or release prep | `Scripts/validate.sh full` |

- **Speed rules:** Reuse `DerivedData/Validation` and `-parallel-testing-enabled NO` (`PARALLEL_WORKERS` defaults to `1` because simulator clones can fail with `RequestDenied` under Xcode 27.1). Target a specific simulator `id=<SIM_ID>` rather than `generic/platform=iOS Simulator` for fast `arm64`-only incremental builds. Don't re-run unit tests after pure View tweaks if they already passed. Only build and install onto a physical iPhone when the user explicitly asks (or for required pre-release physical-device checks like YouTube/VoiceOver).
- **Simulator cleanup:** Once tests or simulator runs finish, shut down only the specific iOS Simulator device(s) booted or used by the current agent/subagent (`xcrun simctl shutdown <SIM_ID>`) — never run `xcrun simctl shutdown all` — so parallel workers running tests or capturing screenshots on other simulators are not disrupted (quit `Simulator.app` only if this agent opened it and no other simulators remain booted).

### Testing Rules

- **Specs, contracts & honesty:** Treat tests as executable specs and the source of truth. Never delete, weaken, or loosen a failing assertion to make a build pass; if requirements are ambiguous or a failure conflicts with existing behavior, clarify with the user instead of guessing. Test observable behavior (returned snapshots, ViewModel state, persisted SwiftData state, accessibility labels/actions) in clear Arrange–Act–Assert flow rather than private internals.
- **Choosing the right test level:** Match the test level to the failure mode:
  - **Unit (`Tests/`, `ProductTests/` with Swift Testing `@Test` / `#expect`):** Pure `Domain/Services/` logic (`Smart*`, `StreakCalculator`, `BackupCodec`, parsers/calculators), catalogs/localization, and ViewModel state machines.
  - **Integration (`Tests/Core/Repositories/`, `ProductTests/`):** Focused vertical slices against a real in-memory or temporary-file `ModelContainer` covering SwiftData persistence, atomic aggregate saves, rollback on failure, idempotency, schema/seed upgrades, and backup import/export.
  - **UI / E2E (`UITests/` with XCTest + XCUIAutomation):** Keep narrow and reserve for high-stakes flows that lower layers cannot catch — relaunch persistence, active-workout recovery/completion, irreversible or destructive actions (deleting workouts/sessions, backup restore overwrites), accessibility/navigation wiring, and real external integrations (`YouTubeIntegrationTests` and pre-release physical-device YouTube/VoiceOver checks). Maintain the five core E2E journeys for both schemes in `WorkoutJourneyTests`.
- **Mocking, doubles & boundaries:** Substitute only at architecture and system boundaries — `Domain/Repositories/` protocols and `Core/` system adapters (`WorkoutTimeSource`, `NetworkAvailabilitySource`, notification, Live Activity, HealthKit, and App Review clients). Never mock pure domain services or SwiftData internals. Prefer stateful in-memory fakes in `Apps/iOS/Tests/Support/` over brittle call-order mocks, keep them faithful to real repository contracts (atomic aggregate replacement, sorting, error throwing), and model realistic failures (`shouldThrow`, `PersistenceError`, missing exercise references, YouTube codes `100`/`101`/`150`/`153`). Exercise real SwiftData repositories against in-memory/temp stores with rollback and migration cases (as in `PersistenceBoundaryTests`).
- **Design for testability:** Keep core algorithms pure in `Domain/Services/` structs (`Sendable`, no SwiftData/SwiftUI, no direct wall-clock `Date()` or system singletons) and inject side effects explicitly through protocols wired at `AppComposition`.
- **Fixtures, parallelism & stability:** Reuse existing helpers and fixtures (`Apps/iOS/Tests/Support/`, `TestCatalogCache`, `ActiveWorkoutTestActions`, snapshot defaults) instead of duplicating setup. Keep every test isolated and parallel-safe (Swift Testing runs tests concurrently by default): use fresh in-memory `ModelContainer`s, unique `UUID()` temp directories cleaned up with `defer`, UUID-isolated UI stores (`ONLYBODY_UI_STORE`), and unique `UserDefaults(suiteName:)` suites — never shared mutable state or order dependence. Never use real-time sleeps in unit/integration tests (advance `ManualWorkoutTimeSource` and synchronize with `waitForSleepers`); in `UITests`, wait on `waitForExistence(timeout:)` or predicates, never fixed sleeps. Never drop assertions, paper over flakes with silent retries, or quarantine/disable failing tests without an explicit tracked follow-up.
- **Legacy & untested code:** Prioritize adding coverage by change frequency, regression history, and cost of data loss (SwiftData persistence/migrations, backup restore, active-workout recovery, `Smart*` generators). Pin current observable behavior with characterization tests first, refactor under that green net, then add clean tests for the new or fixed behavior.
- **Quality verification & metrics:** Treat code coverage as a trend/diagnostic signal, never a target to game with assertion-free tests. Apply a mutation-testing mindset — verify tests would fail if a key branch, boundary, rollback, or unit conversion were inverted — without coupling to private helpers. Use deterministic seeded invariant (property-based) loops where domain invariants fit (`Smart*` duration/muscle/region constraints, `BackupCodec` round-trips, `WeightUnit` conversions, `WorkoutNumberParser` edge cases). Use the `Visual` test plan only for requested captures (`-only-testing`), and manually review `StoreScreenshotTests` / `NativeDesignReviewTests` captures and localization/catalog diffs rather than rubber-stamping regenerated outputs.

### Linting & Tooling

- **Lint & Quality:** Add doc comments on public interfaces, keep secrets out of Git, use generated `Localizable.xcstrings` symbols (`Text(.helloWorld)`), and maintain zero SwiftLint warnings/errors (`swiftlint lint --strict --no-cache`).
- **Xcode MCP (if configured):** Prefer `DocumentationSearch`, `BuildProject`, `GetBuildLog`, `RenderPreview`, `ExecuteSnippet`, and `XcodeRead`/`XcodeWrite`/`XcodeUpdate` over generic alternatives.
