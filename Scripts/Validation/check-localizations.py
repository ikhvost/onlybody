#!/usr/bin/env python3
"""Validate shared UI translations, split catalog tables, and unused UI key hygiene."""
import json
import re
from pathlib import Path

LANGUAGES = {'en', 'uk', 'pl', 'de', 'fr', 'es', 'ja', 'pt-BR', 'zh-Hant', 'sv', 'nl'}
FORBIDDEN_LOCALIZABLE_PREFIXES = ('technique', 'exercise', 'catalog')
UI_SOURCE_DIRS = (
    'Apps/iOS/Sources',
    'Apps/iOS/Products',
    'Apps/iOS/WatchApp',
    'Apps/iOS/WorkoutActivity',
)


def read_lookup(text, label, table=None):
    if table is not None:
        pattern = rf'^\s*"([^"\n]+)":\s*LocalizedStringResource\("(\w+)",\s*table:\s*"{re.escape(table)}"\)\s*,?$'
    else:
        pattern = r'^\s*"([^"\n]+)":\s*(?:LocalizedStringResource\("(\w+)",\s*table:\s*"\w+"\)|\.(\w+))\s*,?$'
    matches = re.findall(pattern, text, re.M | re.S)
    pairs = [(match[0], match[1] or match[2]) if isinstance(match, tuple) and len(match) == 3 else match for match in matches]
    keys = [key for key, _ in pairs]
    if len(keys) != len(set(keys)):
        raise ValueError(f'{label}: duplicate localization keys')
    return dict(pairs)


def read_technique_lookup(text, label):
    """Parse ExerciseTechniqueCatalog.swift entries mapping canonical name -> list of keys."""
    entries = {}
    block_re = re.compile(r'^\s*"([^"\n]+)":\s*\[(.*?)\]\s*,?', re.M | re.S)
    item_re = re.compile(r'LocalizedStringResource\("(\w+)",\s*table:\s*"ExerciseTechnique"\)')
    for name, body in block_re.findall(text):
        if name in entries:
            raise ValueError(f'{label}: duplicate technique catalog key {name}')
        keys = item_re.findall(body)
        if not keys:
            raise ValueError(f'{label}: empty technique entries for {name}')
        entries[name] = keys
    return entries


def validate_exercise_lookup(rows, lookup, strings, product):
    names = {row['name'] for row in rows}
    missing = names - lookup.keys()
    foreign = lookup.keys() - names
    if missing or foreign:
        raise ValueError(f'{product}: missing exercise translations {sorted(missing)}; foreign keys {sorted(foreign)}')
    referenced = set(lookup.values())
    for symbol in referenced:
        if symbol not in strings:
            raise ValueError(f'{product}: missing translation resource {symbol}')
    extra = strings.keys() - referenced
    if extra:
        raise ValueError(f'{product}: unreferenced exercise translation keys {sorted(extra)}')


def parameters(value):
    matches = re.findall(r'%(?:(\d+)\$)?(lld|@)', value)
    return sorted((int(position) if position else index, kind)
                  for index, (position, kind) in enumerate(matches, 1))


def validate_catalog_entries(strings, label, check_urls=True):
    for key, entry in strings.items():
        if set(entry.get('localizations', {})) != LANGUAGES:
            raise ValueError(f'{label}: incomplete languages for {key}')
        original = entry['localizations']['en']['stringUnit']['value']
        for language, translation in entry['localizations'].items():
            unit = translation['stringUnit']
            if unit.get('state') != 'translated' or not unit.get('value', '').strip():
                raise ValueError(f'{label}: missing/untranslated value for ({key}, {language})')
            if parameters(unit['value']) != parameters(original):
                raise ValueError(f'{label}: format parameter mismatch for ({key}, {language})')
            if check_urls and re.findall(r'https://[^)\s]+', original) != re.findall(r'https://[^)\s]+', unit['value']):
                raise ValueError(f'{label}: URL mismatch for ({key}, {language})')


def find_unused_ui_keys(strings, swift_texts):
    """Return sorted Localizable.xcstrings keys not referenced as `.key` in any Swift source text.

    Matches case-insensitively because Xcode's String Catalog symbol generator normalizes
    acronym casing (e.g., `uiDeleteWorkoutMessage4DBB` -> `.uiDeleteWorkoutMessage4Dbb`).
    """
    combined = '\n'.join(swift_texts)
    referenced = {symbol.lower() for symbol in re.findall(r'\.([a-z][A-Za-z0-9]*)\b', combined)}
    return sorted(key for key in strings if key.lower() not in referenced)


def validate(root):
    source = root / 'Apps/iOS/Sources'
    localizable = json.loads((source / 'Localizable.xcstrings').read_text())['strings']
    info_strings = json.loads((source / 'InfoPlist.xcstrings').read_text())['strings']
    catalog_labels = json.loads((source / 'Domain/Catalog/CatalogLabels.xcstrings').read_text())['strings']

    leaked = sorted(
        key for key in localizable
        if any(key.startswith(prefix) for prefix in FORBIDDEN_LOCALIZABLE_PREFIXES)
    )
    if leaked:
        raise ValueError(f'Localizable.xcstrings must not contain split catalog keys: {leaked[:10]}')

    overlap = (localizable.keys() & info_strings.keys()) | (localizable.keys() & catalog_labels.keys()) | (info_strings.keys() & catalog_labels.keys())
    if overlap:
        raise ValueError(f'Resource keys must be unambiguous across shared catalogs: {sorted(overlap)[:10]}')

    validate_catalog_entries(localizable, 'Localizable.xcstrings')
    validate_catalog_entries(info_strings, 'InfoPlist.xcstrings')
    validate_catalog_entries(catalog_labels, 'CatalogLabels.xcstrings')

    labels = read_lookup((source / 'Domain/Catalog/CatalogLocalization.swift').read_text(), 'Shared labels', table='CatalogLabels')
    referenced_labels = set(labels.values())
    if referenced_labels != catalog_labels.keys():
        missing = sorted(referenced_labels - catalog_labels.keys())
        extra = sorted(catalog_labels.keys() - referenced_labels)
        raise ValueError(f'CatalogLabels.xcstrings mismatch: missing={missing}, extra={extra}')

    watch_info_path = root / 'Apps/iOS/WatchApp/InfoPlist.xcstrings'
    if watch_info_path.is_file():
        watch_info = json.loads(watch_info_path.read_text())['strings']
        validate_catalog_entries(watch_info, watch_info_path.name)

    swift_texts = []
    for rel_dir in UI_SOURCE_DIRS:
        base = root / rel_dir
        if base.is_dir():
            swift_texts.extend(path.read_text() for path in base.rglob('*.swift'))
    unused_ui = find_unused_ui_keys(localizable, swift_texts)
    if unused_ui:
        raise ValueError(f'Unused keys in Localizable.xcstrings: {unused_ui}')

    total_count = len(localizable) + len(info_strings) + len(catalog_labels)
    for product, seed_rel in [
        ('OnlyBody', 'Scripts/StoreGenerator/SeedData.json'),
        ('OnlyWeights', 'Scripts/StoreGenerator/OnlyWeights/SeedData.json'),
    ]:
        rows = json.loads((root / seed_rel).read_text())
        product_root = root / f'Apps/iOS/Products/{product}'

        exercise_strings = json.loads((product_root / 'Resources/ExerciseCatalog.xcstrings').read_text())['strings']
        validate_catalog_entries(exercise_strings, f'{product}/ExerciseCatalog.xcstrings')
        exercise_lookup = read_lookup(
            (product_root / 'Catalog/ExerciseLocalizationCatalog.swift').read_text(),
            product,
            table='ExerciseCatalog',
        )
        validate_exercise_lookup(rows, exercise_lookup, exercise_strings, product)
        for row in rows:
            for label in row['equipment'] + row['primaryMuscles'] + row['secondaryMuscles']:
                if label not in labels:
                    raise ValueError(f'{product}: missing CatalogLabels entry for {label}')

        technique_strings = json.loads((product_root / 'Resources/ExerciseTechnique.xcstrings').read_text())['strings']
        validate_catalog_entries(technique_strings, f'{product}/ExerciseTechnique.xcstrings')
        technique_lookup = read_technique_lookup(
            (product_root / 'Catalog/ExerciseTechniqueCatalog.swift').read_text(),
            f'{product}/ExerciseTechniqueCatalog',
        )
        expected_names = {row['name'] for row in rows}
        if technique_lookup.keys() != expected_names:
            raise ValueError(f'{product}: ExerciseTechniqueCatalog exercise mismatch')
        referenced_tips = {tip for tips in technique_lookup.values() for tip in tips}
        if referenced_tips != technique_strings.keys():
            missing = sorted(referenced_tips - technique_strings.keys())
            extra = sorted(technique_strings.keys() - referenced_tips)
            raise ValueError(f'{product}/ExerciseTechnique.xcstrings mismatch: missing={missing}, extra={extra}')

        print(f'{product}: {len(rows)} exercises and {len(technique_strings)} technique cues verified.')

    print(
        f'{total_count} shared resources ({len(localizable)} UI, {len(catalog_labels)} labels, '
        f'{len(info_strings)} InfoPlist) + per-product catalogs complete in {", ".join(sorted(LANGUAGES))}; '
        'no unused UI keys.'
    )


if __name__ == '__main__':
    try:
        validate(Path(__file__).resolve().parents[2])
    except ValueError as error:
        raise SystemExit(str(error)) from error
