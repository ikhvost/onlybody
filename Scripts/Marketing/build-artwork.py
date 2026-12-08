#!/usr/bin/env python3
"""Assemble the input manifest for the editable artwork renderer."""
import argparse
import json
from pathlib import Path

root = Path(__file__).resolve().parents[2]
review = root / 'Assets/Marketing'
artwork = review / 'Artwork'
copy = json.loads((review / 'screenshot-copy.json').read_text())
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--captures', type=Path, default=review / 'Captures')
args = parser.parse_args()
captures = args.captures.resolve()
if not captures.is_relative_to(review):
    parser.error('Captures must be inside Assets/Marketing so the local renderer can load them.')

DEVICES = [
    ('iPhone-6.9', 1320, 2868),
    ('iPhone-6.3', 1206, 2622),
]

cards = []
expected = 0
for product, languages in copy.items():
    for language, headlines in languages.items():
        for device, width, height in DEVICES:
            expected += len(headlines)
            for index, (headline, emphasis) in enumerate(headlines, 1):
                sources = sorted((captures / product / device / language / 'Store').glob(f'*-0{index}-*.png'))
                if not sources:
                    continue
                assert len(sources) == 1, f'Expected 1 source for {product}/{device}/{language}/0{index}, got {len(sources)}'
                stem = f'{product}-{language}-{device}-{index:02}'
                cards.append({
                    'product': product,
                    'language': language,
                    'device': device,
                    'index': index,
                    'normal': headline,
                    'accent': emphasis,
                    'headline': headline + ' ' + emphasis,
                    'width': width,
                    'height': height,
                    'file': stem + '.png',
                    'source': sources[0].relative_to(review).as_posix(),
                })
(artwork / 'manifest.json').write_text(json.dumps(cards, ensure_ascii=False, indent=2) + '\n')
print(f'Built {len(cards)}/{expected} editable artwork cards.')
if len(cards) < expected:
    print(f'Missing source screenshots: {expected - len(cards)}. Add captures under {captures}.')
