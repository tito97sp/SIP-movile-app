# SIP Riego – mobile app for SIP irrigation controllers

Android app (Flutter; iPhone-ready codebase) to operate a [SIP](https://github.com/tito97sp/SIP)
irrigation controller running on a Raspberry Pi **in the field, with no internet anywhere**:
neither the Pi nor the phone needs a connection. The phone talks to the Pi directly, over

* **Wi-Fi** – the Pi runs its own hotspot (`10.42.0.1`), the app joins it with one tap, or
* **Bluetooth Low Energy** – through the `mobile_bridge` SIP plugin, protected by a pairing PIN.

The user explicitly picks Wi-Fi or Bluetooth on each controller card; the last one used is highlighted.

<p>
<img src="docs/screenshots/1_controllers.png" width="19%">
<img src="docs/screenshots/2_status.png" width="19%">
<img src="docs/screenshots/3_programs.png" width="19%">
<img src="docs/screenshots/4_program_editor.png" width="19%">
<img src="docs/screenshots/5_settings.png" width="19%">
</p>

## Field workflow

1. **Once, at installation** (on the Pi, see *Raspberry Pi setup*): enable the plugin, create the hotspot,
   print the QR label from *SIP › Plugins › Mobile App Bridge* and stick it inside the controller box.
2. **On the phone**: *Add controller › Scan QR label*. Name, Bluetooth id, PIN and Wi-Fi credentials are
   filled in from the label. Type the SIP passphrase only if it is enabled in SIP.
3. Tap **Wi-Fi** or **Bluetooth** on the controller card.

## Features (v1)

| Tab | What you can do |
|---|---|
| Status | System on/off, rain delay, manual mode, start/stop single stations with a duration, *Stop all*, live state of every station (polls every 4 s on Wi-Fi, 8 s on BLE) |
| Programs | List, enable/disable, run now, create/edit/delete (weekdays, even/odd days, every N days, repeats within the day, single or per-station durations) |
| Run once | Water selected stations now, in sequence |
| Log | Watering history by day, clear log |
| Settings | Controller options, station names/flags, change passphrase, export/apply configuration files, connection info |

Spanish and English (follows the phone language). Several controllers can be saved; secrets
(PIN, Wi-Fi password, passphrase) are stored in the Android Keystore.

### Groundwork for batch configuration

Every connection stores a full copy of the controller configuration on the phone (`sip-config` JSON:
options, stations, programs). It can be exported/shared even while disconnected, and a configuration
file can be applied to a controller in one atomic, validated step (dry run first). A future offline
editor only needs to edit this document and push it on the next connection. See
[docs/config-format.md](docs/config-format.md).

## Raspberry Pi setup

Requires the SIP branch that contains `plugins/mobile_bridge.py` (Raspberry Pi OS Bookworm or newer,
Pi 3/4/5 or Zero 2 W with built-in Bluetooth):

```bash
cd ~/SIP
sudo tools/mobile_bridge/setup.sh ble        # bless + segno, enables the plugin
sudo tools/mobile_bridge/setup.sh hotspot    # optional: wlan0 becomes hotspot "SIP-xxxxxx"
sudo systemctl restart sip3.service           # or sip.service
```

Then open *Plugins › Mobile App Bridge* in the SIP web UI and print the label.
Note: in hotspot mode the Pi's Wi-Fi no longer joins other networks (use Ethernet for maintenance).

## Install the app

Every push builds an APK in GitHub Actions (*Actions › Android APK › Artifacts*). Download
`app-release.apk` and install it on the phone (allow "install unknown apps"). Without signing secrets
the APK is signed with a debug key: fine for sideloading, not for the Play Store. To sign properly, add
the secrets listed in `.github/workflows/android.yml`.

## Development

```bash
flutter pub get
flutter analyze && flutter test        # unit + widget tests
flutter run                            # with a phone connected
```

Code map:

```
lib/core/transport/   HttpTransport (Wi-Fi), BleTransport (flutter_blue_plus), hotspot join
lib/core/protocol/    BLE framing + PIN challenge/response (mirror of SIP plugins/_ble_bridge.py)
lib/core/api/         SipApi: typed calls to SIP endpoints, independent of the link
lib/core/model/       Programs, controller state, pairing QR, device profiles
lib/core/storage/     Device list (prefs + keystore), cached configurations / backups
lib/state/            DevicesModel, ControllerSession (connect, poll, actions)
lib/ui/               Screens and tabs
lib/l10n/             app_en.arb, app_es.arb
```

More: [BLE protocol](docs/ble-protocol.md) · [Configuration format](docs/config-format.md) ·
[Testing against a real SIP](docs/testing.md)

### Licensing note

`flutter_blue_plus` is pinned to 1.34.5 (BSD-3). Versions 2.x use a license that requires a paid
license for commercial use — review it before upgrading.

### iPhone

The code is cross-platform and `ios/` contains the needed permission texts. Joining the hotspot
automatically is Android-only for now (on iOS the user joins the Wi-Fi from Settings, or uses BLE).
Building for iOS needs a Mac with Xcode.
