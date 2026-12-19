import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/update/update_service.dart';

enum UpdateStage { idle, checking, available, upToDate, downloading, installing, failed }

/// Self-update from GitHub releases (Android only; iOS updates go through
/// TestFlight / App Store).
class UpdateModel extends ChangeNotifier {
  UpdateModel({UpdateService? service, this.supported = !kIsWeb}) : _service = service ?? UpdateService();

  final UpdateService _service;
  final bool supported;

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
    notifyListeners();
    if (canSelfUpdate) await check(silent: true);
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
