# YouTube Video Selection & Player Checklist

Applies to **OnlyBody** and **OnlyWeights**.

## 1. Per-Video Selection Rules

Check every item below before adding or replacing a video, changing a `videoID`, `author`, or `startSeconds`:

- **Exact exercise & equipment match:** Demonstrates the exact exercise variation, stance/grip, and equipment (e.g., bench vs. floor, dumbbells vs. barbell, kneeling vs. standing).
- **Clear form & presentation:** Accurate technique and a clean camera angle showing the full range of motion. Prefer short, direct demonstrations (~15–90 s), or set `startSeconds` directly to the movement demo (skipping intros). If narrated, clear natural English (or clean visual-only / minimal-text demo).
- **Landscape 16:9 preferred:** Horizontal 16:9 video fits the app's horizontal player (`240 pt` height). Vertical YouTube Shorts are allowed only as a rare exception when no solid 16:9 demonstration exists.
- **Reputable original source (no channel cap):** Official fitness brand, coaching library, or credible coach — avoid obvious re-uploads or spam channels. There is **no artificial cap on channel share**; reusing reliable libraries freely is encouraged for consistency.
- **Working embed & uniqueness:** Public video that plays in the official YouTube IFrame Player API without errors `100`, `101`, `150`, or `153`, with a unique `videoID` within the product catalog.

## 2. Player & Release Checks

Check only when modifying the player integration or preparing a release (not repeated per video):

- Official YouTube IFrame Player API in `WKWebView` only; no stream extraction, downloading, or offline caching.
- Correct HTTP `Referer` and `origin` (`https://ikhvost.onlybody`, `https://ikhvost.onlyweights`).
- Player viewport at least `200 × 200` CSS px; controls, branding, ads, YouTube links, and our `Video by …` attribution remain visible and unobstructed.
- No paywall gating YouTube playback.
- Recoverable handling for errors `100`, `101`, `150`, `153`, offline state, and timeouts; run `YouTubeIntegrationTests` for both schemes after player changes.
- Privacy Policy and Terms reflect YouTube embeds and Google Privacy Policy; spot-check live playback on a physical iPhone before release.

## 3. Updating a Catalog

1. Edit `Scripts/ExerciseMedia/catalog.json` (OnlyBody) or `Scripts/ExerciseMedia/onlyweights.json` (OnlyWeights), keeping each existing `key` unchanged and updating `reviewedOn`.
2. Regenerate Swift catalogs (`Scripts/StoreGenerator/regenerate.sh` or `Scripts/ExerciseMedia/generate.py`) and verify with `python3 Scripts/Validation/check-catalogs.py`.

## Official References

- [YouTube Terms of Service](https://www.youtube.com/t/terms)
- [Required Minimum Functionality](https://developers.google.com/youtube/terms/required-minimum-functionality)
- [IFrame Player API](https://developers.google.com/youtube/iframe_api_reference)
- [Developer Policies](https://developers.google.com/youtube/terms/developer-policies)
- [Google Privacy Policy](https://policies.google.com/privacy)
- [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
