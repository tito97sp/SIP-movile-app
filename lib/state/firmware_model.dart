import 'package:flutter/foundation.dart';

import '../core/update/changelog.dart';
import '../core/update/firmware_service.dart';
import '../core/update/update_service.dart';

enum FirmwareStage { idle, checking, downloading, ready, upToDate, failed }

/// Keeps the latest SIP release for the Raspberry Pi on the phone.
///
/// Whenever the phone has internet (on start, or on demand) it looks for a
/// newer SIP release and downloads it, so it can be installed later on a
/// controller in the field, which has none.
class FirmwareModel extends ChangeNotifier {
  FirmwareModel({FirmwareService? service}) : _service = service ?? FirmwareService();

  final FirmwareService _service;

  /// The package stored on the phone, ready to install.
  FirmwarePackage? package;

  /// SIP's release history, downloaded with [package] (works offline).
  Changelog changelog = Changelog.empty;
  FirmwareStage stage = FirmwareStage.idle;
  double progress = 0;
  String error = '';

  Future<void> init() async {
    package = await _service.stored();
    changelog = await _service.storedChangelog();
    if (package != null) stage = FirmwareStage.ready;
    notifyListeners();
    await check(silent: true);
  }

  /// Is [version] (what a controller runs) older than the stored package?
  bool isNewerThan(String version) {
    final p = package;
    return p != null && version.isNotEmpty && UpdateService.compare(p.version, version) > 0;
  }

  /// [silent]: offline is the normal case and is not an error.
  Future<void> check({bool silent = false}) async {
    if (stage == FirmwareStage.checking || stage == FirmwareStage.downloading) return;
    stage = FirmwareStage.checking;
    error = '';
    notifyListeners();
    try {
      final latest = await _service.latest();
      if (latest == null || (package != null && UpdateService.compare(latest.version, package!.version) <= 0)) {
        stage = package == null ? FirmwareStage.upToDate : FirmwareStage.ready;
      } else {
        stage = FirmwareStage.downloading;
        progress = 0;
        notifyListeners();
        package = await _service.download(latest, onProgress: (f) {
          progress = f;
          notifyListeners();
        });
        changelog = await _service.storedChangelog();
        stage = FirmwareStage.ready;
      }
    } catch (e) {
      error = '$e';
      stage = silent ? (package == null ? FirmwareStage.idle : FirmwareStage.ready) : FirmwareStage.failed;
    }
    notifyListeners();
  }
}
