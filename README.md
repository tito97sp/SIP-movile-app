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

### Demo mode

*Try demo mode* on the controller list opens a simulated controller: 8 stations, 3 programs, a log,
manual runs, run once, rain delay and options that behave like a real SIP on the phone's clock. Nothing
is saved and no hardware is needed: useful to learn the app or show it to someone.

## Features (v1)

| Tab | What you can do |
|---|---|
| Status | System on/off, rain delay, manual mode, start/stop single stations with a duration, *Stop all*, live state of every station (polls every 4 s on Wi-Fi, 8 s on BLE) |
| Programs | *List*: enable/disable, run now, create/edit/delete (weekdays, even/odd days, every N days, repeats within the day, single or per-station durations) |
| Programs › Calendar | Day timeline like the SIP home page: one row per station, solid blocks for what was watered and striped ones for what the programs will water; previous/next day or any date, tap a station for the exact times |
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

Every push builds an APK in GitHub Actions (*Actions › Build apps › Artifacts*). Download
`app-release.apk` and install it on the phone (allow "install unknown apps"). Without signing secrets
the APK is signed with a debug key: fine for sideloading, not for the Play Store. To sign properly, add
the secrets listed in `.github/workflows/build.yml`.

### Releases and in-app updates (Android)

Commits follow [Conventional Commits](https://www.conventionalcommits.org/) and versions
[Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`). Pull requests are squash-merged,
so their title is the commit that counts (CI checks it):

| Commit | Example | New version |
|--------|---------|-------------|
| `feat:` | `feat: avisos de lluvia` | minor (0.4.0 → 0.5.0) |
| `fix:`, `perf:` | `fix(ble): reconectar tras reiniciar` | patch (0.4.0 → 0.4.1) |
| `feat!:` or `BREAKING CHANGE:` in the body | `feat!: nuevo formato de configuración` | major (0.4.0 → 1.0.0) |
| `docs:`, `chore:`, `ci:`, `test:`, `refactor:`, `style:`, `build:` | `docs: instalación` | none |

On each push to `main`, CI works out the version with `tool/changelog.py`, creates the tag and the
release with the changelog as its notes, and attaches `changelog.json`. `version:` in `pubspec.yaml`
is only used by local builds. Pushing a `v*` tag by hand releases that version.

```bash
python3 tool/changelog.py next                    # next version (empty: nothing to release)
python3 tool/changelog.py notes --version 0.5.0   # release notes in Markdown
python3 tool/changelog_test.py
```

The changelog reaches the user three ways: the app bundles its own (`assets/changelog.json`,
rewritten by CI) and shows *What's new* once after an update and from the menu; the update banner
shows what the new APK brings; and for the controller, the phone keeps SIP's `changelog.json` with
the downloaded package and the controller serves its own at `/api/v1/changelog`, so *See changes*
works offline, before installing and after (also on the "updated" notice).

CI builds `sip-riego-1.1.0.apk` and attaches it to a GitHub release. When the
phone has internet, the app checks the latest release at start-up (or *menu › Check for updates*), shows
a banner and, on *Update now*, downloads the APK, verifies its SHA-256 and opens the Android installer.
Versions with a suffix (`1.2.0-beta`) become pre-releases and are not offered.

Requirements:

- **Stable signing key.** Android installs an update only if it is signed with the same key, so tag
  builds fail without the `ANDROID_KEYSTORE_*` secrets. Phones that installed a debug-signed APK must
  uninstall it once before the first signed one.
- **Public releases.** The app reads `api.github.com/repos/<repo>/releases/latest` without credentials,
  so the repository (or a separate releases repository, set at build time with
  `--dart-define=UPDATE_REPO=owner/name`) must be public.
- iPhone apps cannot update themselves; they update through SideStore (see *iPhone*), TestFlight or the App Store.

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

GitHub Actions does not build the iOS app at the moment (the `ios` job was removed because GitHub's
macOS runners were not available). New releases carry over the `sidestore.json` of the last iPhone
build, so the SideStore source keeps working but offers no newer version. Installing on an iPhone
always requires signing with an Apple account:

* **SideStore (free Apple ID, no Mac)**: releases with an iOS build carry `sip-riego-X.Y.Z.ipa`
  (unsigned) and `sidestore.json`, a SideStore/AltStore source. Add this source once in SideStore
  (*Sources › +*):

  ```
  https://github.com/tito97sp/SIP-movile-app/releases/latest/download/sidestore.json
  ```

  SideStore then installs *SIP Riego*, signs it on the phone with your Apple ID, refreshes the 7-day
  signature in the background and offers every new iOS build as an update. The IPA has no
  entitlements (free accounts cannot sign Hotspot Configuration), so join the controller's Wi-Fi
  from Settings; Bluetooth works normally. The source is generated by
  `.github/scripts/sidestore_source.py`.
* **Free Apple ID + Mac with Xcode**: open `ios/Runner.xcworkspace`, select your team and run on the
  connected iPhone (Debug). The app expires after 7 days. Free accounts cannot use the Hotspot
  Configuration capability, so join the controller's Wi-Fi from Settings (Bluetooth works normally).
* **Apple Developer Program**: enable the *Hotspot Configuration* and *Access WiFi Information*
  capabilities for the app id `com.sipirrigation.sipMobile`, then distribute through **TestFlight**
  (recommended for field users) or ad hoc. Release builds include `ios/Runner/Runner.entitlements`,
  so the app joins the controller's hotspot by itself (iOS shows a "Join network?" alert once).
