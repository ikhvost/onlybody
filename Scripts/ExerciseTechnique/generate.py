#!/usr/bin/env python3
"""Validate technique cue authoring data and generate xcstrings + Swift catalogs."""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
LANGUAGES = ('en', 'uk', 'pl', 'de', 'fr', 'es', 'ja', 'pt-BR', 'zh-Hant', 'sv', 'nl')
PRODUCTS = (
    ('OnlyBody', ROOT / 'Scripts/StoreGenerator/SeedData.json'),
    ('OnlyWeights', ROOT / 'Scripts/StoreGenerator/OnlyWeights/SeedData.json'),
)
XCSTRINGS_PATH = ROOT / 'Apps/iOS/Sources/Localizable.xcstrings'
TECHNIQUE_TABLE = 'ExerciseTechnique'
TECHNIQUE_KEY_RE = re.compile(r'^technique\w+Tip\d$')
LOOKUP_RE = re.compile(r'^\s*"([^"\n]+)":\s*LocalizedStringResource\("(\w+)",\s*table:\s*"ExerciseCatalog"\)\s*,?$', re.M | re.S)


class ValidationError(Exception):
    """Raised when authoring data or localization lookups fail validation."""


def read_lookup(path: Path, label: str) -> dict[str, str]:
    pairs = LOOKUP_RE.findall(path.read_text())
    keys = [key for key, _ in pairs]
    if len(keys) != len(set(keys)):
        raise ValidationError(f'{label}: duplicate localization keys in {path}')
    return dict(pairs)


def swift_string(value: str) -> str:
    escaped = value.replace('\\', '\\\\').replace('"', '\\"')
    return f'"{escaped}"'


def validate_and_build(tips_path: Path):
    if not tips_path.exists():
        raise ValidationError(f'Missing tips file: {tips_path}')
    tips_data = json.loads(tips_path.read_text())
    if not isinstance(tips_data, dict):
        raise ValidationError('tips.json must be a JSON object keyed by canonical exercise name')

    seed_orders: dict[str, list[str]] = {}
    lookups: dict[str, dict[str, str]] = {}
    ordered_names: list[str] = []
    seen_names: set[str] = set()

    for product, seed_path in PRODUCTS:
        rows = json.loads(seed_path.read_text())
        names = [row['name'] for row in rows]
        seed_orders[product] = names
        for name in names:
            if name not in seen_names:
                seen_names.add(name)
                ordered_names.append(name)
        catalog_path = ROOT / f'Apps/iOS/Products/{product}/Catalog/ExerciseLocalizationCatalog.swift'
        lookups[product] = read_lookup(catalog_path, product)
        missing_lookup = set(names) - lookups[product].keys()
        if missing_lookup:
            raise ValidationError(f'{product}: missing ExerciseLocalizationCatalog entries: {sorted(missing_lookup)}')

    # Verify shared exercises map to the same exercise symbol across products.
    symbol_by_name: dict[str, str] = {}
    for product, _ in PRODUCTS:
        for name in seed_orders[product]:
            symbol = lookups[product][name]
            if not symbol.startswith('exercise') or len(symbol) <= len('exercise'):
                raise ValidationError(f'{product}: unexpected exercise symbol {symbol!r} for {name!r}')
            previous = symbol_by_name.get(name)
            if previous is not None and previous != symbol:
                raise ValidationError(
                    f'Shared exercise {name!r} maps to different symbols: {previous!r} vs {symbol!r}'
                )
            symbol_by_name[name] = symbol

    missing = seen_names - tips_data.keys()
    foreign = tips_data.keys() - seen_names
    if missing:
        raise ValidationError(f'Missing technique tips for {len(missing)} exercise(s): {sorted(missing)[:10]}')
    if foreign:
        raise ValidationError(f'Foreign exercise key(s) in tips.json: {sorted(foreign)[:10]}')

    generated_strings_by_product: dict[str, dict[str, dict]] = {product: {} for product, _ in PRODUCTS}
    tip_symbols_by_name: dict[str, list[str]] = {}
    all_generated_keys: set[str] = set()

    for name in ordered_names:
        entries = tips_data[name]
        if not isinstance(entries, list) or not (2 <= len(entries) <= 3):
            raise ValidationError(f'{name!r}: expected 2 or 3 tips, got {len(entries) if isinstance(entries, list) else type(entries).__name__}')

        seen_per_lang: dict[str, set[str]] = {lang: set() for lang in LANGUAGES}
        base_symbol = symbol_by_name[name][len('exercise'):]
        tip_symbols: list[str] = []

        for index, tip in enumerate(entries, start=1):
            if not isinstance(tip, dict) or set(tip.keys()) != set(LANGUAGES):
                raise ValidationError(f'{name!r} tip {index}: must have exact keys {LANGUAGES}')
            for lang in LANGUAGES:
                text = tip[lang]
                if not isinstance(text, str):
                    raise ValidationError(f'{name!r} tip {index} [{lang}]: must be a string')
                if not text or text != text.strip():
                    raise ValidationError(f'{name!r} tip {index} [{lang}]: must be non-empty and trimmed')
                if '%' in text:
                    raise ValidationError(f'{name!r} tip {index} [{lang}]: must not contain %: {text!r}')
                limit = 90 if lang == 'en' else 130
                if len(text) > limit:
                    raise ValidationError(
                        f'{name!r} tip {index} [{lang}]: length {len(text)} exceeds {limit}: {text!r}'
                    )
                if text in seen_per_lang[lang]:
                    raise ValidationError(f'{name!r} [{lang}]: duplicate tip {text!r}')
                seen_per_lang[lang].add(text)

            key = f'technique{base_symbol}Tip{index}'
            tip_symbols.append(key)
            all_generated_keys.add(key)
            entry = {
                'extractionState': 'manual',
                'localizations': {
                    lang: {
                        'stringUnit': {
                            'state': 'translated',
                            'value': tip[lang],
                        }
                    }
                    for lang in LANGUAGES
                },
            }
            for product, _ in PRODUCTS:
                if name in seed_orders[product]:
                    generated_strings_by_product[product][key] = entry

        tip_symbols_by_name[name] = tip_symbols

    xcstrings = json.loads(XCSTRINGS_PATH.read_text())
    existing_strings = xcstrings['strings']
    leaked_technique_keys = sorted(key for key in existing_strings if TECHNIQUE_KEY_RE.match(key))
    if leaked_technique_keys:
        filtered_strings = {
            key: value
            for key, value in existing_strings.items()
            if not TECHNIQUE_KEY_RE.match(key)
        }
        xcstrings['strings'] = filtered_strings
        cleaned_localizable_text: str | None = json.dumps(xcstrings, ensure_ascii=False, indent=2) + '\n'
    else:
        cleaned_localizable_text = None

    technique_outputs: dict[Path, str] = {}
    catalog_outputs: dict[Path, str] = {}
    for product, _ in PRODUCTS:
        xc_path = ROOT / f'Apps/iOS/Products/{product}/Resources/{TECHNIQUE_TABLE}.xcstrings'
        xc_payload = {
            'sourceLanguage': 'en',
            'strings': generated_strings_by_product[product],
            'version': '1.0',
        }
        technique_outputs[xc_path] = json.dumps(xc_payload, ensure_ascii=False, indent=2) + '\n'

        lines = [
            '// Generated by Scripts/ExerciseTechnique/generate.py.',
            'import Foundation',
            '',
            f'/// Offline technique cues for the {product} catalog, keyed by stable persisted names.',
            'nonisolated enum ExerciseTechniqueCatalog { // swiftlint:disable:this type_body_length',
            '    /// Returns localized cues for a catalog exercise, or an empty list for custom exercises.',
            '    static func tips(for name: String) -> [LocalizedStringResource] { resources[name] ?? [] }',
            '',
            '    private static let resources: [String: [LocalizedStringResource]] = [',
        ]
        for name in seed_orders[product]:
            lines.append(f'        {swift_string(name)}: [')
            for symbol in tip_symbols_by_name[name]:
                lines.append(f'            LocalizedStringResource("{symbol}", table: "{TECHNIQUE_TABLE}"),')
            lines.append('        ],')
        lines.extend([
            '    ]',
            '}',
            '',
        ])
        if len(lines) >= 780:
            lines.insert(1, '// swiftlint:disable file_length')
            lines.insert(-1, '// swiftlint:enable file_length')
        out_path = ROOT / f'Apps/iOS/Products/{product}/Catalog/ExerciseTechniqueCatalog.swift'
        catalog_outputs[out_path] = '\n'.join(lines)

    return cleaned_localizable_text, technique_outputs, catalog_outputs, len(ordered_names), len(all_generated_keys)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='Verify generated files match disk without writing.')
    parser.add_argument('--tips', type=Path, default=HERE / 'tips.json')
    args = parser.parse_args()

    try:
        cleaned_localizable_text, technique_outputs, catalog_outputs, exercise_count, tip_count = validate_and_build(args.tips)
    except ValidationError as error:
        print(f'Error: {error}', file=sys.stderr)
        raise SystemExit(1) from error

    targets: list[tuple[Path, str]] = [*technique_outputs.items(), *catalog_outputs.items()]
    if cleaned_localizable_text is not None:
        targets.append((XCSTRINGS_PATH, cleaned_localizable_text))

    if args.check:
        stale = [
            str(path.relative_to(ROOT))
            for path, expected in targets
            if not path.exists() or path.read_text() != expected
        ]
        if stale:
            print(
                f'Outdated technique files ({", ".join(stale)}). Run python3 Scripts/ExerciseTechnique/generate.py',
                file=sys.stderr,
            )
            raise SystemExit(1)
        print(f'Exercise technique catalogs current ({exercise_count} exercises, {tip_count} cues).')
        return

    for path, content in targets:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)
    print(f'Generated technique catalogs ({exercise_count} exercises, {tip_count} cues).')


if __name__ == '__main__':
    main()
