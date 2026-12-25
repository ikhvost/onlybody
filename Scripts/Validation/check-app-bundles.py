#!/usr/bin/env python3
"""Check product identity and resource isolation in built app bundles."""
import hashlib
import json
import plistlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
products = Path(sys.argv[1])
icons = []
for product in ('OnlyBody', 'OnlyWeights'):
    bundle = products / f'{product.lower()}.app'
    info = plistlib.loads((bundle / 'Info.plist').read_bytes())
    assert info['CFBundleIdentifier'] == f'ikhvost.{product.lower()}', product
    assert info['CFBundleDisplayName'] == product, product
    assert info.get('CFBundlePackageType') == 'APPL', f'{product}: invalid application package type'
    assert info.get('UIDeviceFamily') == [1], f'{product}: release must target iPhone only'
    assert info['UILaunchStoryboardName'] == 'LaunchScreen', product
    assert info.get('NSSupportsLiveActivities') is True, product
    extensions = list((bundle / 'PlugIns').glob('*.appex'))
    assert [extension.name for extension in extensions] == [f'{product.lower()}WorkoutActivity.appex'], extensions
    extension_info = plistlib.loads((extensions[0] / 'Info.plist').read_bytes())
    assert extension_info['CFBundleIdentifier'] == f'{info["CFBundleIdentifier"]}.WorkoutActivity', product
    assert extension_info.get('CFBundleDisplayName') == product, f'{product}: invalid Live Activity display name'
    assert extension_info['NSExtension']['NSExtensionPointIdentifier'] == 'com.apple.widgetkit-extension', product
    for key in ('CFBundleShortVersionString', 'CFBundleVersion'):
        assert extension_info[key] == info[key], (product, key)
    watch_apps = list((bundle / 'Watch').glob('*.app'))
    assert [app.name for app in watch_apps] == [f'{product.lower()}Watch.app'], watch_apps
    watch_app = watch_apps[0]
    watch_info = plistlib.loads((watch_app / 'Info.plist').read_bytes())
    assert watch_info['CFBundleIdentifier'] == f'{info["CFBundleIdentifier"]}.watchkitapp', product
    assert watch_info.get('WKCompanionAppBundleIdentifier') == info['CFBundleIdentifier'], product
    assert watch_info.get('CFBundleDisplayName') == product, f'{product}: invalid Watch display name'
    assert watch_info.get('WKApplication') is True, f'{product}: Watch app missing WKApplication'
    for key in ('CFBundleShortVersionString', 'CFBundleVersion'):
        assert watch_info[key] == info[key], (product, 'Watch', key)
    assert (watch_app / 'PrivacyInfo.xcprivacy').is_file(), f'{product}: Watch missing PrivacyInfo.xcprivacy'
    assert watch_info.get('CFBundleIcons', {}).get('CFBundlePrimaryIcon', {}).get('CFBundleIconName') == 'AppIcon', (
        f'{product}: Watch missing primary AppIcon'
    )
    assert (watch_app / 'Assets.car').is_file(), f'{product}: Watch missing compiled Assets.car'
    assert (bundle / 'rest-complete.wav').is_file(), product
    privacy_path = bundle / 'PrivacyInfo.xcprivacy'
    assert privacy_path.is_file(), f'{product}: missing PrivacyInfo.xcprivacy'
    privacy = plistlib.loads(privacy_path.read_bytes())
    assert privacy.get('NSPrivacyTracking') is False, f'{product}: unexpected NSPrivacyTracking'
    assert privacy.get('NSPrivacyTrackingDomains') == [], f'{product}: unexpected NSPrivacyTrackingDomains'
    collected = privacy.get('NSPrivacyCollectedDataTypes', [])
    assert len(collected) == 5, f'{product}: unexpected collected data types count'
    for entry in collected:
        assert entry.get('NSPrivacyCollectedDataTypeLinked') is False, f'{product}: linked data not expected'
        assert entry.get('NSPrivacyCollectedDataTypeTracking') is False, f'{product}: tracking not expected'
    accessed_apis = privacy.get('NSPrivacyAccessedAPITypes', [])
    assert any(
        api.get('NSPrivacyAccessedAPIType') == 'NSPrivacyAccessedAPICategoryUserDefaults'
        for api in accessed_apis
    ), f'{product}: missing UserDefaults accessed API declaration'
    stores = list(bundle.rglob('*.store'))
    assert len(stores) == 1, stores
    expected = ROOT / f'Apps/Products/{product}/iOS/Resources/SeedStore/default.store'
    assert stores[0].read_bytes() == expected.read_bytes(), product
    assert not list(bundle.rglob('*.store-wal')) and not list(bundle.rglob('*.store-shm')), product
    assert not list(bundle.rglob('SeedData.json')), product
    languages = ('de', 'en', 'es', 'fr', 'ja', 'nl', 'pl', 'pt-BR', 'sv', 'uk', 'zh-Hant')
    for table in ('Localizable.strings', 'CatalogLabels.strings', 'ExerciseCatalog.strings', 'ExerciseTechnique.strings'):
        for language in languages:
            assert (bundle / f'{language}.lproj' / table).is_file(), f'{product}: missing {language}.lproj/{table}'
    for isolated_bundle in (watch_app, extensions[0]):
        for forbidden_table in ('CatalogLabels.strings', 'ExerciseCatalog.strings', 'ExerciseTechnique.strings'):
            assert not list(isolated_bundle.rglob(forbidden_table)), (
                f'{product}: {isolated_bundle.name} must not bundle {forbidden_table}'
            )
    product_icons = sorted(bundle.glob('AppIcon*.png'))
    assert product_icons, product
    icons.append({icon.name: hashlib.sha256(icon.read_bytes()).hexdigest() for icon in product_icons})
    if product == 'OnlyWeights':
        media = ROOT / 'Scripts/ExerciseMedia'
        video_ids = {row['videoID'] for row in json.loads((media / 'onlyweights.json').read_text())}
        binaries = [(bundle / info['CFBundleExecutable']).read_bytes()]
        binaries.extend(path.read_bytes() for path in bundle.rglob('*.dylib'))
        for video_id in video_ids:
            assert any(video_id.encode() in binary for binary in binaries), \
                f'OnlyWeights: missing Release video {video_id}'
        assert not list(bundle.rglob('onlyweights-candidates.json')), 'Review register must not ship'
        print(f'OnlyWeights: all {len(video_ids)} catalog video IDs are present in Release binaries.')
    print(f'{product}: bundle identity, icon, launch screen, Live Activity, rest sound and isolated seed verified.')
assert icons[0] != icons[1], 'Products must have different icons'
