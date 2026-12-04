#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
    echo 'Usage: Scripts/validate.sh [quick|smoke|full] [onlybody|onlyweights]'
}

if [[ $# -gt 2 ]]; then
    usage >&2
    exit 1
fi

mode=${1:-quick}
case "$mode" in
    quick|smoke|full) ;;
    *) usage >&2; exit 1 ;;
esac

if [[ $# -eq 2 ]]; then
    if [[ "$mode" == full ]]; then
        echo 'full mode always validates both products; omit the product filter.' >&2
        exit 1
    fi
    case "$2" in
        onlybody|onlyweights) products=("$2") ;;
        *) usage >&2; exit 1 ;;
    esac
else
    products=(onlybody onlyweights)
fi

parallel_workers="${PARALLEL_WORKERS:-1}"
if [[ ! "$parallel_workers" =~ ^[1-9][0-9]*$ ]]; then
    echo "PARALLEL_WORKERS must be a positive integer: $parallel_workers" >&2
    exit 1
fi
if [[ "$mode" == quick || "$parallel_workers" == 1 ]]; then
    parallel_flags=(-parallel-testing-enabled NO)
else
    parallel_flags=(-parallel-testing-enabled YES -maximum-concurrent-test-simulator-destinations "$parallel_workers")
fi

expected=$(cat .xcode-version)
actual=$(xcodebuild -version | awk 'NR == 1 { print $2 }')
if [[ "$actual" != "$expected" && "${ALLOW_OLDER_XCODE:-0}" != "1" ]]; then
    echo "Expected Xcode $expected; selected $actual. Select it using DEVELOPER_DIR."
    echo "ALLOW_OLDER_XCODE=1 enables explicitly non-target compatibility checks."
    exit 1
fi
: "${DESTINATION:?Set DESTINATION to an installed iOS Simulator destination}"
output="${VALIDATION_OUTPUT:-$(mktemp -d /tmp/apps-validation-XXXXXX)}"
derived_data="${VALIDATION_DERIVED_DATA:-$PWD/DerivedData/Validation}"
mkdir -p "$output"
echo "Validation mode: $mode (products: ${products[*]}; parallel workers: $parallel_workers; Visual captures are opt-in)"
echo "Build cache: $derived_data"

python3 Scripts/Validation/test_validators.py
python3 Scripts/Validation/test_validation_workflow.py
python3 Scripts/Validation/check-boundaries.py
python3 Scripts/Validation/check-catalogs.py
python3 Scripts/Validation/check-localizations.py
swiftlint lint --strict --no-cache

for product in "${products[@]}"; do
    selection=()
    case "$mode" in
        quick)
            selection=("-only-testing:${product}Tests")
            ;;
        smoke)
            if [[ "$product" == onlybody ]]; then
                selection=(
                    "-only-testing:onlybodyTests"
                    "-only-testing:onlybodyUITests/WorkoutJourneyTests/testCreateSurvivesRelaunch"
                    "-only-testing:onlybodyUITests/WorkoutJourneyTests/testCompleteWritesOneSession"
                    "-only-testing:onlybodyUITests/LibraryFilterTests"
                    "-only-testing:onlybodyUITests/LanguageSettingsTests"
                    "-only-testing:onlybodyUITests/ControlAccessibilityTests"
                )
            else
                selection=(
                    "-only-testing:onlyweightsTests"
                    "-only-testing:onlyweightsUITests/WorkoutJourneyTests/testCompleteWritesOneSession"
                    "-only-testing:onlyweightsUITests/LibraryFilterTests"
                    "-only-testing:onlyweightsUITests/ControlAccessibilityTests"
                )
            fi
            ;;
        full)
            ;;
    esac
    xcodebuild test -project Apps/iOS/Apps.xcodeproj -scheme "$product" \
        -testPlan Functional ${selection[@]+"${selection[@]}"} \
        -destination "$DESTINATION" "${parallel_flags[@]}" \
        -derivedDataPath "$derived_data" -resultBundlePath "$output/$product-Tests.xcresult"
    if [[ "$mode" == full ]]; then
        xcodebuild build -project Apps/iOS/Apps.xcodeproj -scheme "$product" \
            -configuration Release -destination 'generic/platform=iOS Simulator' \
            -derivedDataPath "$derived_data" CODE_SIGNING_ALLOWED=NO
    fi
done

if [[ "$mode" != full ]]; then
    echo "Validation artifacts: $output"
    exit 0
fi

python3 Scripts/Validation/check-app-bundles.py "$derived_data/Build/Products/Release-iphonesimulator"
if [[ "$actual" == "$expected" ]]; then
    swift run --package-path Scripts/StoreGenerator --scratch-path "$derived_data/StoreGenerator" \
        StoreGenerator "$output/onlybody-generated.store" Scripts/StoreGenerator/SeedData.json
    swift run --package-path Scripts/StoreGenerator --scratch-path "$derived_data/StoreGenerator" \
        StoreGenerator "$output/onlyweights-generated.store" Scripts/StoreGenerator/OnlyWeights/SeedData.json
else
    echo "Generator target-toolchain validation skipped: Swift 6.4 required."
fi
echo "Validation artifacts: $output"
