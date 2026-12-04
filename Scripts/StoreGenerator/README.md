# Exercise catalogs

Authoring inputs: `SeedData.json` for OnlyBody and `OnlyWeights/SeedData.json` for OnlyWeights. Apps read bundled SQLite and generated Swift metadata, never these JSON files.

Names are compatibility keys: renaming requires an alias migration. Existing installs merge bundled entries by exact name while preserving stored UUIDs and history. Saving a workout materializes selected new entries atomically; never replace a user's database. Generator models must match the app's persistence schema.

Muscle tags are qualitative primary/supporting roles, not measured activation. See [muscle assumptions](../MuscleDiagrams/muscle-audit.md) and [OnlyWeights variants and references](OnlyWeights/README.md). The legacy `frequencyPreference` field remains for store compatibility; generation ignores saved preferences.

## Regeneration

From the repository root, run the helper script (defaults to `all`, or pass `OnlyBody` / `OnlyWeights`):

```sh
bash Scripts/StoreGenerator/regenerate.sh
```

It regenerates `ExerciseMuscleCatalog.swift`, `ExerciseDemonstrationCatalog.swift`, and `default.store` using the shared `DerivedData/Validation/StoreGenerator` scratch path, then runs `python3 Scripts/Validation/check-catalogs.py`.

Individual commands when needed:

```sh
python3 Scripts/StoreGenerator/generate-muscles.py
python3 Scripts/ExerciseMedia/generate.py
swift run --package-path Scripts/StoreGenerator --scratch-path DerivedData/Validation/StoreGenerator StoreGenerator Apps/iOS/Products/OnlyBody/Resources/SeedStore/default.store Scripts/StoreGenerator/SeedData.json
```

For OnlyWeights:

```sh
python3 Scripts/StoreGenerator/generate-muscles.py --seed Scripts/StoreGenerator/OnlyWeights/SeedData.json --output Apps/iOS/Products/OnlyWeights/Catalog/ExerciseMuscleCatalog.swift
python3 Scripts/ExerciseMedia/generate.py --seed Scripts/StoreGenerator/OnlyWeights/SeedData.json --catalog Scripts/ExerciseMedia/onlyweights.json --output Apps/iOS/Products/OnlyWeights/Catalog/ExerciseDemonstrationCatalog.swift --allow-missing
swift run --package-path Scripts/StoreGenerator --scratch-path DerivedData/Validation/StoreGenerator StoreGenerator Apps/iOS/Products/OnlyWeights/Resources/SeedStore/default.store Scripts/StoreGenerator/OnlyWeights/SeedData.json
python3 Scripts/Validation/check-catalogs.py
```

Without arguments, the metadata scripts still target OnlyBody. OnlyBody continues to require complete video coverage; `--allow-missing` permits a partial or empty OnlyWeights media catalog but still rejects duplicate or unknown exercise names and invalid entries. Existing exercise names remain the compatibility keys within each product. Never use a user's store as generator output.

For validation, generate to a new `/tmp/*.store` path. Only replace a shipping seed for an intentional catalog update. Generation refuses stores containing workouts or sessions. WAL/SHM sidecars must not be committed or bundled.

Complete the [video checklist](../ExerciseMedia/CHECKLIST.md) before media changes. For new exercises within the existing schema and stable keys, regenerate the affected metadata and bundled seed, then run `Scripts/validate.sh quick` for both schemes. Existing key renames/removals and schema changes require `full`; automated checks do not complete content review.

## Stable exercise keys

Exercise `name` values are persisted keys. `CatalogKeys.json` registers them separately for OnlyBody and OnlyWeights. Add a new key explicitly when adding a new exercise; keep every existing key unchanged. A canonical rename/removal requires separate compatibility work. For display-only renaming, edit translations instead. Generators do not rewrite this registry. Run `python3 Scripts/Validation/check-catalogs.py` after changes.
