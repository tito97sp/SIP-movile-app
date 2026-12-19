#!/usr/bin/env python3
"""Write the SideStore/AltStore source that lists the iPhone build of a release.

SideStore reads this file from a fixed URL (the latest release's asset), offers the IPA it
points to and re-signs it on the phone with the user's own Apple ID.

Usage: sidestore_source.py <ipa> <version> <build> <download-url> <icon-url> <out.json>
"""
import datetime
import json
import os
import plistlib
import sys
import zipfile


def main(ipa, version, build, download_url, icon_url, out):
    with zipfile.ZipFile(ipa) as z:
        name = next(n for n in z.namelist() if n.endswith('.app/Info.plist') and n.count('/') == 2)
        info = plistlib.loads(z.read(name))

    # SideStore refuses an app whose usage descriptions do not match the source, so copy them.
    privacy = {k: v for k, v in info.items() if k.endswith('UsageDescription')}
    source = {
        'name': 'SIP Riego',
        'identifier': 'io.github.tito97sp.sip-riego',
        'subtitle': 'Builds de la app SIP Riego desde GitHub',
        'website': 'https://github.com/tito97sp/SIP-movile-app',
        'tintColor': '#2F5D62',
        'apps': [{
            'name': info.get('CFBundleDisplayName', 'SIP Riego'),
            'bundleIdentifier': info['CFBundleIdentifier'],
            'developerName': 'tito97sp',
            'subtitle': 'Controla tu programador de riego SIP',
            'localizedDescription': 'App para manejar el programador de riego SIP por la wifi del '
                                    'controlador o por Bluetooth, sin internet.',
            'iconURL': icon_url,
            'tintColor': '#2F5D62',
            'category': 'utilities',
            'versions': [{
                'version': version,
                'buildVersion': build,
                'date': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
                'downloadURL': download_url,
                'size': os.path.getsize(ipa),
                'minOSVersion': info.get('MinimumOSVersion', '15.0'),
            }],
            # The IPA carries no entitlements: a free Apple ID cannot sign Hotspot Configuration.
            'appPermissions': {'entitlements': [], 'privacy': privacy},
        }],
        'news': [],
    }
    with open(out, 'w', encoding='utf-8') as f:
        json.dump(source, f, ensure_ascii=False, indent=2)
        f.write('\n')


if __name__ == '__main__':
    if len(sys.argv) != 7:
        sys.exit(__doc__)
    main(*sys.argv[1:])
