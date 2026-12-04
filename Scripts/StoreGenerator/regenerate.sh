#!/bin/bash
# Regenerate product muscle/media Swift catalogs and bundled seed SQLite stores, then verify everything.
set -euo pipefail
cd "$(dirname "$0")/../.."

usage() {
    echo 'Usage: Scripts/StoreGenerator/regenerate.sh [OnlyBody|OnlyWeights|all]'
}

if [[ $# -gt 1 ]]; then
    usage >&2
    exit 1
fi

target=${1:-all}
case "$target" in
    OnlyBody|OnlyWeights|all) ;;
    *) usage >&2; exit 1 ;;
esac

scratch_path="${VALIDATION_DERIVED_DATA:-$PWD/DerivedData/Validation}/StoreGenerator"

regenerate_onlybody() {
    python3 Scripts/StoreGenerator/generate-muscles.py
    python3 Scripts/ExerciseMedia/generate.py
    swift run --package-path Scripts/StoreGenerator --scratch-path "$scratch_path" \
        StoreGenerator Apps/iOS/Products/OnlyBody/Resources/SeedStore/default.store \
        Scripts/StoreGenerator/SeedData.json
}

regenerate_onlyweights() {
    python3 Scripts/StoreGenerator/generate-muscles.py \
        --seed Scripts/StoreGenerator/OnlyWeights/SeedData.json \
        --output Apps/iOS/Products/OnlyWeights/Catalog/ExerciseMuscleCatalog.swift
    python3 Scripts/ExerciseMedia/generate.py \
        --seed Scripts/StoreGenerator/OnlyWeights/SeedData.json \
        --catalog Scripts/ExerciseMedia/onlyweights.json \
        --output Apps/iOS/Products/OnlyWeights/Catalog/ExerciseDemonstrationCatalog.swift \
        --allow-missing
    swift run --package-path Scripts/StoreGenerator --scratch-path "$scratch_path" \
        StoreGenerator Apps/iOS/Products/OnlyWeights/Resources/SeedStore/default.store \
        Scripts/StoreGenerator/OnlyWeights/SeedData.json
}

if [[ "$target" == OnlyBody || "$target" == all ]]; then
    regenerate_onlybody
fi
if [[ "$target" == OnlyWeights || "$target" == all ]]; then
    regenerate_onlyweights
fi

python3 Scripts/Validation/check-catalogs.py
