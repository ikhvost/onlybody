# Changelog

Changes for OnlyBody and OnlyWeights, newest version first. Record the app version,
build number when assigned and user-facing changes for each update.

## 2.9.0 — Build 13

- Exercise sharing via Universal Links (`https://onlybody.app/ob/e/<slug>` in OnlyBody and `https://onlybody.app/ow/e/<slug>` in OnlyWeights): native share button on every catalog exercise detail screen (`MovementDetailView`) copying a clean link, direct navigation to the shared exercise on warm or cold launch (resetting view state cleanly if another exercise is already open), and `302` App Store fallback redirects when the target app is not installed.
- Opening a shared exercise link during an active workout presents it in a sheet over the session without interrupting timers, with a one-tap **Add to workout** action that returns to the workout's exercise list.
- Added Universal Links website configuration (`Website/dist/.well-known/apple-app-site-association`, `_headers`, `_redirects`) and the `com.apple.developer.associated-domains` entitlement.

[App Store release notes in 12 locales](Assets/Marketing/Releases/2.9.0/README.md).

### Preparation record

- Version `2.9.0`, build `13`, is assigned to both products in
  `Apps/iOS/Configuration/App.xcconfig` and verified through archive preparation.
  Upload and App Review submission are separate steps.
- YouTube player integration and exercise media catalogs are unchanged since `2.5.0`;
  manual pre-submission playback spot-check remains documented in `Scripts/ExerciseMedia/CHECKLIST.md`.

## 2.8.0 — Build 12

- Optional Apple Health (HealthKit) workout sync (`Settings → Training`): off by default, requests write-only permission to save completed workouts locally (`Functional Strength Training` in OnlyBody, `Traditional Strength Training` in OnlyWeights) with start time, end time, duration, and workout name, and removes matching workouts when deleting a session in `Log`. Updated `Website/dist/privacy/index.html`.
- One-tap starter workout programs on the empty `Train` screen (four tailored presets per app), saved atomically as editable plans.
- 7- and 30-day muscle volume heatmap in `Log` with front and back anatomy shading, primary and secondary muscle highlighting, and set breakdown.
- Configurable weekly workout streak (Monday–Sunday, 1–7 days/week goal) replacing the strict daily streak across `Log`, `Settings`, `Completion`, and JSON backups.
- Keep Screen Awake during active workouts (on by default, toggleable in `Settings → Training`, persisted in JSON backups).
- Pre-fill previous working weight per set in Smart workouts while keeping Smart-generated target reps and preserving remaining set weights on set removal.
- Fixed a Release compilation issue in `BodyweightApp` for `PreviewHealthWorkoutClient`.

[App Store release notes in 12 locales](Assets/Marketing/Releases/2.8.0/README.md).

### Preparation record

- Version `2.8.0`, build `12`, is assigned to both products in
  `Apps/iOS/Configuration/App.xcconfig` and verified through archive preparation.
  Upload and App Review submission are separate steps.
- YouTube player integration and exercise media catalogs are unchanged since `2.5.0`;
  manual pre-submission playback spot-check remains documented in `Scripts/ExerciseMedia/CHECKLIST.md`.

## 2.7.0 — Build 11

- Added an isometric hold timer and seconds-based tracking during active workouts.
- Expanded localization to 11 languages by adding Spanish, Japanese, Brazilian Portuguese, Traditional Chinese, Swedish, and Dutch across the interface, exercise catalogs, and technique cues.
- Updated `PrivacyInfo.xcprivacy` to reflect zero cross-app tracking and non-linked YouTube embed categories.
- Recorded localized release preparation and refreshed App Store marketing assets in `Assets/Marketing/Releases/2.7.0/README.md`.

## 2.6.0 — Build 10

- Offline exercise technique cues: concise 2–3 bullet cues on every exercise detail screen (`MovementDetailView`), localized across all five languages without requiring video or network access, alongside refined exercise names and UI localizations.
- Add and remove exercises during active workouts (`+ Add Exercise` and trailing swipe removal) without modifying the saved workout template.
- Edit and delete saved sessions in `Log` (sets, reps, weight and duration) with recalculated personal records, progress charts and streaks.
- Native Swift Charts exercise progress trends and personal record cards in exercise history, reachable from both `Log` and `Library` (`MovementDetailView`).
- Accessibility improvements across both apps: VoiceOver navigation, focus order and custom actions, Voice Control input labels and actions, Reduced Motion cross-fade back transitions, higher contrast action buttons and Log metadata, Differentiate Without Color Alone indicators and Dark Interface consistency (verified on physical iPhone).
- Strict numeric input filtering in reps, weight and rest fields.

### Preparation record

- Version `2.6.0`, build `10`, is assigned to both products in
  `Apps/iOS/Configuration/App.xcconfig` and verified through archive preparation.
  Upload and App Review submission are separate steps.
- YouTube player integration and exercise media catalogs are unchanged since `2.5.0`;
  manual pre-submission playback spot-check remains documented in `Scripts/ExerciseMedia/CHECKLIST.md`.

## 2.5.0 — Build 9

- Local data backup and export (`Settings → Data`): back up and restore all
  workouts, training history and preferences as a local JSON file, or export
  completed workout history to CSV.
- Grouped equipment filters in Library and exercise pickers for faster
  browsing.
- Improved Smart Selection daily rotation, exercise balance and ordering.
- Upgraded YouTube exercise demonstrations across both catalogs with clearer
  16:9 form cues.
- Occasional system App Store review prompt after completed workouts, shown
  only outside active training.
- OnlyBody: expanded the bodyweight exercise catalog from 100 to 140 exercises
  (+40 exercises across shoulders, triceps, biceps, forearms/grip and home
  back) with muscle diagrams, five-language localizations and video
  demonstrations.

[App Store release notes in five languages](Assets/Marketing/Releases/2.5.0/README.md)
include the OnlyBody catalog expansion separately.

### Preparation record

- Version `2.5.0`, build `9`, is assigned to both products in
  `Apps/iOS/Configuration/App.xcconfig` and verified through archive preparation.
  Upload and App Review submission are separate steps.
- Video catalog updates follow `Scripts/ExerciseMedia/CHECKLIST.md`; physical-iPhone
  playback spot-check remains a manual pre-submission step.

## 2.4.0 — Build 8

- Redesigned post-workout completion screen with session metrics, personal records,
  muscles trained, an expandable exercise breakdown with history links, and a
  shareable workout card.
- In-app language switcher (`Settings → General → Language`) to follow iOS or
  switch immediately between English, Ukrainian, Polish, German and French,
  updating the interface, exercise search and sorting, calendar labels, reminders
  and Live Activities.
- Workout muscle maps in overview, builder and an active-workout sheet, plus
  Smart workout refresh to generate an alternative daily exercise lineup.
- Improved active-workout set controls with a pill "Add set" button and
  swipe-right deletion for any unfinished set while keeping at least one set.
- OnlyWeights: expanded the gym exercise catalog from 105 to 184 exercises
  (+79 exercises and 10 equipment types, including kettlebell and machine
  variations) with muscle diagrams, five-language localizations and video
  demonstrations.

[App Store release notes in five languages](Assets/Marketing/Releases/2.4.0/README.md)
include the OnlyWeights catalog expansion separately.

### Preparation record

- Version `2.4.0`, build `8`, is assigned to both products in
  `Apps/iOS/Configuration/App.xcconfig` and verified through archive preparation.
  Upload and App Review submission are separate steps.
- Media review remains partial. The [dated release review](Scripts/ExerciseMedia/Reviews/2026-12-04/v2.4.0-RELEASE-REVIEW.md)
  is a local, gitignored record; see the [media review status](Scripts/ExerciseMedia/README.md)
  for outstanding content, physical-device and agreement checks.

## 2.3.0 — Build 7

- Resume an unfinished workout automatically after reopening the app, with its
  exercise order, set progress, reps, weight and elapsed time preserved.
  Expired rest periods do not restart after returning.
- Add or remove sets during an active workout without changing the saved plan.
  New sets copy the last set; only the last unfinished set can be removed.
- Replace reps and weight more easily: fields clear when focused and restore
  their previous value when left empty. Set editing uses smoother animations.
- Generate more compact Smart workouts: main exercises come first with four
  sets, followed by assistance exercises with two or three sets. Plans use fewer
  exercises and account for training and rest time.
- See elapsed workout time in Live Activities and a clearer selected row in Log.
- OnlyBody: added the kneeling Ab Wheel Rollout, bringing the catalog to
  100 exercises, with equipment, muscle details and translations.
- Removed unused exercise difficulty ratings. Existing workouts, history and
  daily plans remain compatible; the SwiftData schema is unchanged.

[App Store release notes in five languages](Assets/Marketing/Releases/2.3.0/README.md)
include the OnlyBody-only addition separately.

### Preparation record

- Version `2.3.0`, build `7`, is assigned to both products through archive
  overrides. Upload and App Review submission are separate steps.
- Media review remains partial. The [dated release review](Scripts/ExerciseMedia/Reviews/2026-11-14/v2.3.0-RELEASE-REVIEW.md)
  is a local, gitignored record; see the [media review status](Scripts/ExerciseMedia/README.md)
  for outstanding content, physical-device and agreement checks.

## 2.2.0 — Build 6

- Simplified Smart selection: choose muscle groups, then duration, equipment and
  injury restrictions, and open the regular workout editor. Difficulty levels
  and permanent exercise exclusions are no longer part of Smart selection.
- Add, remove, reorder or replace today's exercises using the full app catalog,
  and edit sets, reps and rest. Manual changes are not limited by the automatic
  selection's muscle, equipment, injury or duration rules.
- Open exercise guides directly from the editor without losing the draft.
  Save or start any nonempty workout with valid numeric parameters; duration
  after editing is an estimate.
- Keep daily variations and today's saved edits. Unsaved changes require
  confirmation before being discarded, and an open draft survives midnight.
- Replace exercises freely during an active workout, while retaining the
  protection for exercises with completed sets.
- Preserve existing workouts, history, daily lists and stored preferences
  without changing the database schema.

[App Store release notes in five languages](Assets/Marketing/Releases/2.2.0/README.md)
apply to both apps.

### Preparation record

- Version `2.2.0`, build `6`, is assigned to both products. Archive preparation,
  upload and App Review submission are separate steps.
- Media review remains partial. The [release checklist review](Scripts/ExerciseMedia/Reviews/2026-11-11/v2.2.0-RELEASE-REVIEW.md)
  is a local, gitignored record; see the [media review status](Scripts/ExerciseMedia/README.md)
  for the outstanding content, physical-device and agreement checks.

## 2.1.0 — Build 5

- Follow an active workout and its rest countdown on the Lock Screen and in the
  Dynamic Island on supported iPhones.
- With rest timer sound enabled and notification permission granted, get an
  alert when rest ends, even with the screen locked.

[App Store release notes in five languages](Assets/Marketing/Releases/2.1.0/README.md)
apply to both apps.

## 2.0.0 — Source checkpoint

### Added

- Workout overview with scheduled days, exercises in training order, planned set
  counts, and a breakdown and map of the muscles trained. Edit or start a workout
  directly from the overview.
- An exercise list before and during a workout, with editable reps and weight for
  each set, including completed sets. A compact rest timer stays visible while
  browsing the list or logging results.
- Drag to reorder exercises in the workout editor and during a session. Replace
  an exercise directly from its card. Changes made during a session stay in that
  session.
- 34 new OnlyBody exercises (65 → 99) and 45 new OnlyWeights exercises (60 → 105),
  with localized names, muscle and equipment details, and video demonstrations.
  OnlyWeights also updated 25 existing demonstrations.
- An App Store review link in Settings for each app.

### Improved

- System Liquid Glass tab navigation and controls, centered navigation titles,
  and larger touch targets across both apps.
- A streamlined workout editor with separate manual and automatic creation
  options, quicker access to exercise selection, and protection against losing
  unsaved edits. Each workout keeps its original style when edited.
- Equipment filters in the exercise library and picker, plus clearer exercise
  terminology across English, Ukrainian, Polish, German, and French.
- Direct access to the embedded YouTube player from exercise details, with retry
  and recovery after a lost connection. The separate in-app video consent screen
  and tracking authorization prompt were removed.

### Fixed

- Exercise defaults use the latest completed performance, and workout history
  displays the actual reps and weight for each completed set.
- Workout duration estimates and automatic exercise selection better account for
  time spent training and resting.
- Improved numeric keyboard dismissal and entry of weights starting at zero.

### Preparation record

- `v2.0.0` marks this source checkpoint. The App Store build number is pending.
- Video review remains partial. See the [media review status](Scripts/ExerciseMedia/README.md)
  for the completed browser checks and outstanding physical-iPhone playback and
  content review.

## 1.0 — Build 2

Initial version for iPhone. Both apps use version `1.0` and build `2`.

### Added in 1.0

- OnlyBody for bodyweight training with 65 exercises; OnlyWeights for gym training
  with 60 exercises and its own catalog, equipment and branding.
- Workout creation, editing and reuse, plus generated routines with configurable
  sets, repetitions, duration and rest periods.
- Set-by-set workout tracking, reps and weight logging, rest timers with sound,
  and previous exercise results available during a workout.
- Workout history, training activity, statistics and exercise history.
- Exercise search and filters, muscle diagrams, difficulty and equipment details,
  and optional YouTube demonstrations with author attribution.
- Scheduled workout reminders, notification settings, and kilogram/pound units.
- English, Ukrainian, Polish, German and French interfaces and exercise catalogs.
- On-device workout storage and offline planning and logging, without an account.
- Settings links for support, Privacy Policy and Terms of Use.

### Changed in build 2

- Embedded YouTube playback requires system tracking authorization and versioned
  local consent. Updated permission explanations in all five languages and added
  external YouTube playback choices.
- Limited both apps to iPhone.
- Improved shared navigation controls, exercise picker sizing and tap targets.

### Preparation record

- The last saved local checkpoint records both `1.0 (2)` builds uploaded and
  selected on 2026-10-28. Submission and public release were not confirmed.
- The 2026-10-31 validation record reports passing tests, lint, catalog and
  architecture checks, both Release builds, bundle checks and seed generation.
- That checkpoint still had Content Rights declarations pending for both apps
  and App Privacy publication pending for OnlyBody. YouTube media review remained
  partial; dated evidence stays in the local, gitignored
  `Scripts/ExerciseMedia/Reviews/` archive.
