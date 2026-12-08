#!/usr/bin/env python3
"""Export named release screenshots from a successful focused XCTest result."""
import argparse
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile

ALL_LANGUAGES = ['en', 'uk', 'pl', 'de', 'fr', 'es', 'ja', 'pt-BR', 'zh-Hant', 'sv', 'nl']
DEVICE_DIMENSIONS = {
    'iPhone-6.9': (1320, 2868),
    'iPhone-6.3': (1206, 2622),
}

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('result', type=Path)
parser.add_argument('output', type=Path)
parser.add_argument('--product', choices=['OnlyBody', 'OnlyWeights'], required=True)
parser.add_argument('--device', choices=['iPhone-6.9', 'iPhone-6.3', 'iPhone'], default='iPhone-6.9')
parser.add_argument(
    '--language',
    default='en',
    help='Language tag (e.g. en, uk, pt-BR), comma-separated tags, or "all"',
)
args = parser.parse_args()

device = 'iPhone-6.9' if args.device == 'iPhone' else args.device
expected_size = DEVICE_DIMENSIONS[device]

multi_language = args.language == 'all' or ',' in args.language
if args.language == 'all':
    languages = ALL_LANGUAGES
elif ',' in args.language:
    languages = [part.strip() for part in args.language.split(',') if part.strip()]
else:
    languages = [args.language]

for lang in languages:
    if not re.fullmatch(r'[a-z]{2,3}(?:-[A-Za-z0-9]{2,8})*', lang):
        parser.error(f'Use a language tag such as en, uk or pt-BR (got {lang}).')

summary = json.loads(subprocess.check_output([
    'xcrun', 'xcresulttool', 'get', 'test-results', 'summary', '--path', str(args.result), '--compact'
], text=True))
if summary.get('failedTests', 0) or summary.get('passedTests', 0) == 0:
    raise SystemExit('Only passing test results may be exported as release screenshots')

with tempfile.TemporaryDirectory(prefix='release-screenshots-') as scratch:
    subprocess.run([
        'xcrun', 'xcresulttool', 'export', 'attachments', '--path', str(args.result),
        '--output-path', scratch, '--filter', '*.png'
    ], check=True, stdout=subprocess.DEVNULL)
    manifest = json.loads((Path(scratch) / 'manifest.json').read_text())

    for language in languages:
        prefix = args.product if language == 'en' else f'{args.product}-{language}'
        out_dir = (args.output / language) if multi_language else args.output
        out_dir.mkdir(parents=True, exist_ok=True)
        records = []
        seen_labels = set()
        for case in manifest:
            for item in case['attachments']:
                name = item['suggestedHumanReadableName']
                if not name.startswith(prefix + '-'):
                    continue
                label = name.split('_0_', 1)[0]
                if not re.fullmatch(re.escape(prefix) + r'-(?:0[1-7]-[a-z-]+|08-active-workout|qa-[a-z-]+)', label):
                    continue
                if label.endswith('-qa-failure') or label in seen_labels:
                    continue
                seen_labels.add(label)
                source = Path(scratch) / item['exportedFileName']
                data = source.read_bytes()
                if data[:8] != b'\x89PNG\r\n\x1a\n':
                    raise SystemExit(f'Not PNG: {source}')
                width, height = struct.unpack('>II', data[16:24])
                qa = '-qa-' in label
                extra = label.endswith('-08-active-workout')
                if not qa and (width, height) != expected_size:
                    raise SystemExit(f'Unexpected store screenshot size: {label}: {width}x{height} (expected {expected_size[0]}x{expected_size[1]})')
                sub = 'QA' if qa else ('Extra' if extra else 'Store')
                folder = out_dir / sub
                folder.mkdir(exist_ok=True)
                target = folder / (label + '.png')
                shutil.copyfile(source, target)
                records.append({'file': str(target.relative_to(out_dir)), 'width': width, 'height': height})
        store_count = len([r for r in records if r['file'].startswith('Store/')])
        if store_count != 7:
            raise SystemExit(f'Expected 7 store screenshots for {args.product} / {device} / {language}, got {store_count}')
        (out_dir / 'manifest.json').write_text(json.dumps({
            'product': args.product,
            'language': language,
            'device': device,
            'source': str(args.result.resolve()),
            'capture': 'Genuine simulator screenshots, Debug isolated store with demonstration data; no image rescaling',
            'screenshots': sorted(records, key=lambda r: r['file'])
        }, indent=2) + '\n')
        print(f'Exported {len(records)} images for {args.product} / {device} / {language}')
