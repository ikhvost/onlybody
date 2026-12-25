#!/usr/bin/env python3
"""CLI helper for inspecting, upserting, removing, and auditing string catalog keys."""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LANGUAGES = ('en', 'uk', 'pl', 'de', 'fr', 'es', 'ja', 'pt-BR', 'zh-Hant', 'sv', 'nl')
CATALOG_PATHS = {
    'localizable': ROOT / 'Apps/iOS/Sources/Localizable.xcstrings',
    'catalog-labels': ROOT / 'Apps/iOS/Sources/Domain/Catalog/CatalogLabels.xcstrings',
    'onlybody-exercises': ROOT / 'Apps/iOS/Products/OnlyBody/Resources/ExerciseCatalog.xcstrings',
    'onlyweights-exercises': ROOT / 'Apps/iOS/Products/OnlyWeights/Resources/ExerciseCatalog.xcstrings',
}
UI_SOURCE_DIRS = (
    'Apps/iOS/Sources',
    'Apps/iOS/Products',
    'Apps/iOS/WatchApp',
    'Apps/iOS/WorkoutActivity',
)


def parameters(value: str):
    matches = re.findall(r'%(?:(\d+)\$)?(lld|@)', value)
    return sorted((int(position) if position else index, kind)
                  for index, (position, kind) in enumerate(matches, 1))


def load_catalog(path: Path) -> dict:
    return json.loads(path.read_text())


def save_catalog(path: Path, payload: dict) -> None:
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + '\n')


def validate_translations(key: str, translations: dict) -> None:
    if not isinstance(translations, dict) or set(translations.keys()) != set(LANGUAGES):
        raise ValueError(f'{key}: translations must define exact languages {LANGUAGES}')
    original = translations['en']
    if not isinstance(original, str) or not original.strip():
        raise ValueError(f'{key} [en]: translation must be a non-empty string')
    expected_params = parameters(original)
    expected_urls = re.findall(r'https://[^)\s]+', original)
    for lang in LANGUAGES:
        value = translations[lang]
        if not isinstance(value, str) or not value.strip():
            raise ValueError(f'{key} [{lang}]: translation must be a non-empty string')
        if parameters(value) != expected_params:
            raise ValueError(f'{key} [{lang}]: format parameter mismatch vs en')
        if re.findall(r'https://[^)\s]+', value) != expected_urls:
            raise ValueError(f'{key} [{lang}]: URL mismatch vs en')


def upsert_key(path: Path, key: str, translations: dict) -> None:
    validate_translations(key, translations)
    payload = load_catalog(path)
    payload['strings'][key] = {
        'extractionState': 'manual',
        'localizations': {
            lang: {
                'stringUnit': {
                    'state': 'translated',
                    'value': translations[lang],
                }
            }
            for lang in LANGUAGES
        },
    }
    save_catalog(path, payload)


def remove_key(key: str, catalogs: dict[str, Path] = CATALOG_PATHS) -> list[str]:
    removed_from: list[str] = []
    for name, path in catalogs.items():
        if not path.exists():
            continue
        payload = load_catalog(path)
        if key in payload['strings']:
            del payload['strings'][key]
            save_catalog(path, payload)
            removed_from.append(name)
    return removed_from


def get_key(key: str, catalogs: dict[str, Path] = CATALOG_PATHS) -> dict[str, dict[str, str]]:
    found: dict[str, dict[str, str]] = {}
    for name, path in catalogs.items():
        if not path.exists():
            continue
        strings = load_catalog(path)['strings']
        if key in strings:
            found[name] = {
                lang: strings[key]['localizations'][lang]['stringUnit']['value']
                for lang in LANGUAGES
                if lang in strings[key]['localizations']
            }
    return found


def find_unused_keys(root: Path = ROOT) -> list[str]:
    localizable_path = root / 'Apps/iOS/Sources/Localizable.xcstrings'
    strings = load_catalog(localizable_path)['strings']
    swift_texts = []
    for rel_dir in UI_SOURCE_DIRS:
        base = root / rel_dir
        if base.is_dir():
            swift_texts.extend(path.read_text() for path in base.rglob('*.swift'))
    referenced = {symbol.lower() for symbol in re.findall(r'\.([a-z][A-Za-z0-9]*)\b', '\n'.join(swift_texts))}
    return sorted(key for key in strings if key.lower() not in referenced)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest='command', required=True)

    get_parser = subparsers.add_parser('get', help='Print translations for a key across catalogs.')
    get_parser.add_argument('key')

    upsert_parser = subparsers.add_parser('upsert', help='Validate and insert/update a key across all 11 languages.')
    upsert_parser.add_argument('key')
    upsert_parser.add_argument('--catalog', choices=sorted(CATALOG_PATHS), required=True)
    upsert_parser.add_argument('--json', required=True, help='JSON file path or "-" for stdin.')

    remove_parser = subparsers.add_parser('remove', help='Remove a key from all managed catalogs.')
    remove_parser.add_argument('key')

    subparsers.add_parser('unused', help='List unreferenced keys in Localizable.xcstrings.')

    args = parser.parse_args()
    try:
        if args.command == 'get':
            matches = get_key(args.key)
            if not matches:
                print(f'Key not found: {args.key}', file=sys.stderr)
                raise SystemExit(1)
            print(json.dumps(matches, ensure_ascii=False, indent=2))
        elif args.command == 'upsert':
            raw = sys.stdin.read() if args.json == '-' else Path(args.json).read_text()
            translations = json.loads(raw)
            upsert_key(CATALOG_PATHS[args.catalog], args.key, translations)
            print(f'Upserted {args.key} into {args.catalog}.')
        elif args.command == 'remove':
            removed = remove_key(args.key)
            if not removed:
                print(f'Key not found: {args.key}', file=sys.stderr)
                raise SystemExit(1)
            print(f'Removed {args.key} from: {", ".join(removed)}.')
        elif args.command == 'unused':
            unused = find_unused_keys()
            if unused:
                for key in unused:
                    print(key)
                raise SystemExit(1)
            print('No unused keys in Localizable.xcstrings.')
    except (ValueError, json.JSONDecodeError) as error:
        print(f'Error: {error}', file=sys.stderr)
        raise SystemExit(1) from error


if __name__ == '__main__':
    main()
