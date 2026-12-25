# Exercise Technique Cues

Offline technique cues shown in `MovementDetailView` for every bundled catalog exercise in OnlyBody and OnlyWeights. No runtime JSON or database storage is used; cues compile into each product's `Apps/iOS/Products/<Product>/Resources/ExerciseTechnique.xcstrings` and `ExerciseTechniqueCatalog.swift`.

## Authoring Schema (`tips.json`)

`tips.json` is a JSON object keyed by canonical exercise `name` (in OnlyBody seed order, followed by OnlyWeights seed order; shared exercises such as `"Ab Wheel Rollout"` appear once).

Each value is an array of 2–3 objects, each with the 11 supported language keys:

```json
{
  "Standard Push-Ups": [
    {
      "en": "...",
      "uk": "...",
      "pl": "...",
      "de": "...",
      "fr": "...",
      "es": "...",
      "ja": "...",
      "pt-BR": "...",
      "zh-Hant": "...",
      "sv": "...",
      "nl": "..."
    }
  ]
}
```

## Content Rules

- 3 cues per exercise by default; 2 only if a third cue would be filler.
- Imperative, concrete, and specific to the exercise variant and its equipment: setup, key form point, common mistake or safety point.
- Character limits: `en` ≤ 90 characters; all other supported languages (`uk`, `pl`, `de`, `fr`, `es`, `ja`, `pt-BR`, `zh-Hant`, `sv`, `nl`) ≤ 130 characters.
- Non-empty, trimmed strings, no `%` characters, no emojis, no trailing periods, no rep/weight prescriptions, and no medical claims.
- Natural, idiomatic translations across all supported languages (Ukrainian must use typographic apostrophe `’`, U+2019).

## Regenerating & Validating

```bash
python3 Scripts/ExerciseTechnique/generate.py
python3 Scripts/ExerciseTechnique/generate.py --check
```

`Scripts/Validation/check-catalogs.py` and `Scripts/Validation/check-localizations.py` verify coverage, translations, and generated files.
