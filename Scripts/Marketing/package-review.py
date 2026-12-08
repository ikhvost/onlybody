#!/usr/bin/env python3
"""Verify and package the current iPhone artwork and localized App Store draft fields."""
import hashlib
import json
from pathlib import Path
import struct
import zipfile

root = Path(__file__).resolve().parents[2]
review = root / 'Assets/Marketing'
artwork = review / 'Artwork'
cards = json.loads((artwork / 'manifest.json').read_text())
copy = json.loads((review / 'screenshot-copy.json').read_text())
DEVICE_DIMENSIONS = {
    'iPhone-6.9': (1320, 2868),
    'iPhone-6.3': (1206, 2622),
}
expected = {
    (product, language, device, index)
    for product, languages in copy.items()
    for language, headlines in languages.items()
    for device in DEVICE_DIMENSIONS
    for index in range(1, len(headlines) + 1)
}
actual = {(card['product'], card['language'], card['device'], card['index']) for card in cards}
assert len(cards) == len(expected) and actual == expected, f'Capture every localized card before packaging ({len(cards)}/{len(expected)})'
assert (review / 'localizations').is_dir(), 'Run build-review.py before packaging'
checks = []
archive = review / 'app-store-iphone-review.zip'
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as package:
    for card in cards:
        device = card['device']
        assert device in DEVICE_DIMENSIONS
        expected_size = DEVICE_DIMENSIONS[device]
        path = artwork / card['file']
        data = path.read_bytes()
        assert data[:8] == b'\x89PNG\r\n\x1a\n'
        assert struct.unpack('>II', data[16:24]) == expected_size
        assert data[25] == 2, 'Artwork must be opaque RGB'
        source = review / card['source']
        check = {
            'file': card['file'],
            'device': device,
            'dimensions': f'{expected_size[0]}x{expected_size[1]}',
            'sha256': hashlib.sha256(data).hexdigest(),
            'source_sha256': hashlib.sha256(source.read_bytes()).hexdigest(),
            'bytes': len(data),
        }
        checks.append(check)
        package.write(path, f"{card['product']}/{device}/{card['language']}/screenshots/{card['file']}")
    for path in sorted((review / 'localizations').rglob('*')):
        if path.is_file():
            package.write(path, 'metadata/' + str(path.relative_to(review / 'localizations')))
    package.write(review / 'screenshot-copy.json', 'screenshot-copy.json')
    package.writestr('README.txt', (
        f'Marketing drafts for review.\n{len(cards)} iPhone PNGs across 6.9" (1320 x 2868) and 6.3" (1206 x 2622).\n'
        'Localized metadata and seven feature cards per product/language/display.\n'
        'This package does not publish or upload materials.\n'
    ))
verification = {
    'count': len(checks),
    'dimensions': ['1320x2868', '1206x2622'],
    'format': 'PNG RGB opaque',
    'files': checks,
}
(artwork / 'export-verification.json').write_text(json.dumps(verification, indent=2) + '\n')
print(f'Packaged {len(cards)} iPhone cards and localized metadata: {archive}')
