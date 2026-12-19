import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/update/changelog.dart';
import '../core/update/update_service.dart';

enum UpdateStage { idle, checking, available, upToDate, downloading, installing, failed }

/// Self-update from GitHub releases (Android only; iOS updates go through
/// TestFlight / App Store), and what each version of the app changed.
class UpdateModel extends ChangeNotifier {
  UpdateModel({UpdateService? service, this.supported = !kIsWeb, Future<String> Function()? loadChangelog})
      : _service = service ?? UpdateService(),
        _loadChangelog = loadChangelog ?? (() => rootBundle.loadString('assets/changelog.json'));

  final UpdateService _service;
  final bool supported;
  final Future<String> Function() _loadChangelog;

  /// Last app version whose changes the user has seen.
  static const seenKey = 'app.changelogSeen';

  /// The app's release history, written by CI into the build
  /// (assets/changelog.json, see tool/changelog.py).
  Changelog changelog = Changelog.empty;

  /// Versions installed since the user last looked: shown once after an update.
  Changelog whatsNew = Changelog.empty;

  /// What the available update ([release]) brings, when its release has a changelog.
  Changelog releaseChangelog = Changelog.empty;

  String currentVersion = '';
  UpdateStage stage = UpdateStage.idle;
  ReleaseInfo? release;
  int progress = 0;
  String error = '';
  bool dismissed = false;

  /// Version the last check found on GitHub ('' = none): shown to help diagnose.
  String latestSeen = '';

  bool get canSelfUpdate => supported && !kIsWeb && Platform.isAndroid;
  bool get showBanner =>
      !dismissed && (stage == UpdateStage.available || stage == UpdateStage.downloading ||
          stage == UpdateStage.installing || (stage == UpdateStage.failed && release != null));

  Future<void> init() async {
    try {
      currentVersion = (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
    await loadWhatsNew();
    notifyListeners();
    if (canSelfUpdate) await check(silent: true);
  }

  /// Reads the bundled changelog and works out [whatsNew].
  @visibleForTesting
  Future<void> loadWhatsNew() async {
    try {
      changelog = Changelog.parse(await _loadChangelog());
    } catch (_) {
      changelog = Changelog.empty;
    }
    if (currentVersion.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getString(seenKey) ?? '';
    final upToNow = changelog.between(seen, currentVersion);
    // Never looked (new install, or first version with this feature): only
    // this version's changes, not the whole history.
    whatsNew = seen.isEmpty ? Changelog(upToNow.releases.take(1).toList()) : upToNow;
    if (!whatsNew.hasChanges) await markWhatsNewSeen();
  }

  Future<void> markWhatsNewSeen() async {
    whatsNew = Changelog.empty;
    if (currentVersion.isNotEmpty) {
      await (await SharedPreferences.getInstance()).setString(seenKey, currentVersion);
    }
    notifyListeners();
  }

  /// [silent]: no error state when offline (normal in the field).
  Future<void> check({bool silent = false}) async {
    if (!canSelfUpdate || stage == UpdateStage.downloading) return;
    stage = UpdateStage.checking;
    notifyListeners();
    try {
      final r = await _service.latest();
      latestSeen = r?.version ?? '';
      if (r != null && currentVersion.isNotEmpty && UpdateService.compare(r.version, currentVersion) > 0) {
        release = r;
        stage = UpdateStage.available;
        dismissed = false;
        try {
          releaseChangelog = (await _service.changelog(r)).between(currentVersion, r.version);
        } catch (_) {
          releaseChangelog = Changelog.empty; // the release notes text is still there
        }
      } else {
        stage = UpdateStage.upToDate;
      }
    } catch (e) {
      stage = silent ? UpdateStage.idle : UpdateStage.failed;
      error = '$e';
    }
    notifyListeners();
  }

  /// Downloads the APK (checksum verified) and opens Android's installer.
  Future<void> install() async {
    final r = release;
    if (r == null) return;
    stage = UpdateStage.downloading;
    progress = 0;
    notifyListeners();
    final done = Completer<void>();
    try {
      OtaUpdate()
          .execute(r.apkUrl, destinationFilename: 'sip-riego-${r.version}.apk', sha256checksum: r.sha256)
          .listen((e) {
        switch (e.status) {
          case OtaStatus.DOWNLOADING:
            progress = int.tryParse(e.value ?? '') ?? progress;
          case OtaStatus.INSTALLING:
          case OtaStatus.INSTALLATION_DONE:
            stage = UpdateStage.installing;
            if (!done.isCompleted) done.complete();
          default:
            stage = UpdateStage.failed;
            error = '${e.status.name}${e.value == null ? '' : ': ${e.value}'}';
            if (!done.isCompleted) done.complete();
        }
        notifyListeners();
      }, onError: (Object err) {
        stage = UpdateStage.failed;
        error = '$err';
        if (!done.isCompleted) done.complete();
        notifyListeners();
      });
      await done.future;
    } catch (e) {
      stage = UpdateStage.failed;
      error = '$e';
      notifyListeners();
    }
  }

  void dismiss() {
    dismissed = true;
    notifyListeners();
  }
}
