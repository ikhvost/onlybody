# Exercise Demonstration Catalog

OnlyBody (140 exercises) and OnlyWeights (184 exercises) use the official YouTube IFrame Player API to show exercise demonstrations. Only `key`, `exerciseName`, `videoID`, `author`, and `startSeconds` ship in the compiled Swift catalog (`ExerciseDemonstrationCatalog.swift`); no video files or runtime JSON are bundled in the app. Exercise name matching is exact.

## Selection & Release Rules

See [CHECKLIST.md](CHECKLIST.md) for:
- Per-video selection rules (exercise/equipment accuracy, form and presentation, 16:9 preference with rare Shorts exception, reputable source with no channel cap, working embed and unique `videoID`).
- Player and release checks (only required when modifying the player or preparing a release).

## Authoring JSON Schema

Edit `catalog.json` (OnlyBody) or `onlyweights.json` (OnlyWeights). Each entry uses 6 required fields:

- `key`: stable kebab-case identifier (preserve existing keys when replacing a video).
- `exerciseName`: exact canonical name matching `SeedData.json`.
- `videoID`: unique 11-character YouTube video ID (`[A-Za-z0-9_-]{11}`).
- `author`: channel or creator name displayed as `Video by …`.
- `startSeconds`: non-negative integer offset in seconds (`0` to start from the beginning).
- `reviewedOn`: `YYYY-MM-DD` date of the last selection/replacement check.

## Regenerating & Validating

OnlyBody requires 100% seed coverage; OnlyWeights supports `--allow-missing`:

```bash
# OnlyBody
python3 Scripts/ExerciseMedia/generate.py
python3 Scripts/ExerciseMedia/generate.py --check

# OnlyWeights
python3 Scripts/ExerciseMedia/generate.py \
  --seed Scripts/StoreGenerator/OnlyWeights/SeedData.json \
  --catalog Scripts/ExerciseMedia/onlyweights.json \
  --output Apps/iOS/Products/OnlyWeights/Catalog/ExerciseDemonstrationCatalog.swift \
  --allow-missing
```

Run `python3 Scripts/Validation/check-catalogs.py` after any edit to verify both products. Release bundle validation also verifies that all catalog video IDs are compiled into the OnlyWeights binaries.

## Player Behavior

- Opening Library exercise details immediately prepares a fresh, nonpersistent `WKWebView` with YouTube's own Play button; playback requires user gesture.
- A system network-path monitor replaces the player with an offline placeholder when connectivity is lost and prepares it again without autoplay when connectivity returns.
- The embed uses a `240 pt`-high viewport (minimum width `200 pt`), inline playback, and the lowercase bundle identifier (`https://ikhvost.onlybody` or `https://ikhvost.onlyweights`) as HTTPS `baseURL` and `origin`, with YouTube controls, branding, ads, and fullscreen preserved and unobstructed.
- Backgrounding pauses and suspends media; returning permits manual playback without auto-playing. Leaving details destroys the player.
- Load and buffering deadlines are 20 seconds; failures show a clear message and Retry while keeping the author caption and exercise details intact.
- Previews and UI tests use static fixtures (`ONLYBODY_UI_STORE` in Debug) without contacting YouTube; production always uses the live official player.

## Official Integration References

- [YouTube Terms of Service](https://www.youtube.com/t/terms)
- [Required Minimum Functionality](https://developers.google.com/youtube/terms/required-minimum-functionality)
- [IFrame Player API](https://developers.google.com/youtube/iframe_api_reference)
- [Player Parameters](https://developers.google.com/youtube/player_parameters)
