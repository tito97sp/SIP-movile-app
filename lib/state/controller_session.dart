import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/api/sip_api.dart';
import '../core/model/controller_event.dart';
import '../core/model/controller_models.dart';
import '../core/model/device_profile.dart';
import '../core/model/program.dart';
import '../core/storage/config_store.dart';
import '../core/transport/ble_transport.dart';
import '../core/transport/http_transport.dart';
import '../core/transport/transport.dart';
import '../core/transport/wifi_hotspot.dart';
import '../core/update/changelog.dart';
import '../core/update/firmware_service.dart';
import '../core/update/update_service.dart';
import 'devices_model.dart';

enum SessionState { connecting, connected, failed, disconnected }

/// Installing a SIP package on the controller.
enum PackageStage { idle, uploading, installing, restarting, done, failed }

/// One live connection to one controller, plus the data shown on screen.
class ControllerSession extends ChangeNotifier {
  ControllerSession({
    required this.profile,
    required this.kind,
    required this.devices,
    required this.configs,
    this.transportFactory,
  });

  final DeviceProfile profile;
  final TransportKind kind;
  final DevicesModel devices;
  final ConfigStore configs;

  /// For tests: builds the transport instead of the real Wi-Fi/BLE one.
  final SipTransport Function()? transportFactory;

  SessionState state = SessionState.connecting;
  Object? error;
  bool busy = false;
  bool needsPassphrase = false;

  SipApi? _api;
  SipTransport? _transport;
  Timer? _poll;
  StreamSubscription<void>? _dropSub;
  bool _disposed = false;
  bool _joinFailed = false;

  BridgeInfo? bridge;
  ControllerSettings? settings;
  List<StationStatus> stations = [];
  ControllerOptions? options;
  StationInfo? stationInfo;
  List<Program> programs = [];
  ConfigSnapshot? config;

  /// Key of the transient demo profile (never stored).
  static const demoKey = '__demo__';
  bool get isDemo => profile.key == demoKey;

  SipApi get api => _api!;
  bool get hasBridge => bridge != null;
  int get stationCount => settings?.stations ?? (stationInfo?.names.length ?? 8);
  int get boards => settings?.boards ?? 1;
  bool get individualDurations =>
      (config?.options['idd'] as num?)?.toInt() == 1 ||
      programs.any((p) => p.durations.length > 1);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------- connection

  Future<void> connect() async {
    state = SessionState.connecting;
    error = null;
    needsPassphrase = false;
    _notify();
    try {
      await _closeTransport();
      await _ensurePermissions();
      final t = transportFactory?.call() ?? _buildTransport();
      _transport = t;
      try {
        await t.connect();
      } on TransportException catch (e) {
        // A cached BLE address can go stale (phone reset, Pi reinstalled): rescan once.
        if (kind == TransportKind.ble && profile.bleRemoteId.isNotEmpty &&
            (e.error == TransportError.unreachable || e.error == TransportError.timeout)) {
          profile.bleRemoteId = '';
          await t.close();
          _transport = _buildTransport();
          await _transport!.connect();
        } else {
          rethrow;
        }
      }
      _dropSub = _transport!.onDisconnected.listen((_) {
        state = SessionState.disconnected;
        _poll?.cancel();
        _notify();
      });
      _api = SipApi(_transport!, passphrase: profile.passphrase);
      bridge = await _api!.info();
      final answeredAt = DateTime.now().toUtc();
      await refreshAll();
      profile.lastTransport = kind;
      if (bridge != null && profile.deviceId.isEmpty) profile.deviceId = bridge!.id;
      if (!isDemo) await devices.upsert(profile);
      state = SessionState.connected;
      _startPolling();
      await _checkClock(answeredAt);
      await refreshEvents();
    } on SipAuthException {
      needsPassphrase = true;
      state = SessionState.failed;
      error = const SipAuthException();
    } on TransportException catch (e) {
      state = SessionState.failed;
      error = (kind == TransportKind.wifi && _joinFailed && profile.ssid.isNotEmpty &&
              (e.error == TransportError.unreachable || e.error == TransportError.timeout))
          ? TransportException(TransportError.wifiNotJoined, profile.ssid)
          : e;
    } catch (e) {
      state = SessionState.failed;
      error = e;
    }
    // While SIP restarts after an update, failures are expected: keep waiting.
    if (_restarting && state == SessionState.failed) state = SessionState.connecting;
    _notify();
  }

  SipTransport _buildTransport() {
    switch (kind) {
      case TransportKind.wifi:
        return HttpTransport(
          host: profile.ip,
          port: profile.port,
          onConnect: () async {
            _joinFailed = !await WifiHotspot.join(profile.ssid, profile.wifiPassword);
          },
        );
      case TransportKind.ble:
        return BleTransport(
          bleName: profile.bleName,
          deviceId: profile.deviceId,
          pin: profile.pin,
          knownRemoteId: profile.bleRemoteId.isEmpty ? null : profile.bleRemoteId,
          onRemoteIdLearned: (id) => profile.bleRemoteId = id,
        );
    }
  }

  Future<void> _ensurePermissions() async {
    if (transportFactory != null || !Platform.isAndroid) return;
    final perms = kind == TransportKind.ble
        ? [Permission.bluetoothScan, Permission.bluetoothConnect, Permission.locationWhenInUse]
        : [Permission.locationWhenInUse, Permission.nearbyWifiDevices];
    final result = await perms.request();
    final denied = result.entries
        .where((e) => e.value.isPermanentlyDenied ||
            (e.value.isDenied && e.key != Permission.locationWhenInUse && e.key != Permission.nearbyWifiDevices))
        .toList();
    if (denied.isNotEmpty) {
      throw const TransportException(TransportError.permissionDenied);
    }
  }

  /// Retry after the user typed the SIP passphrase.
  Future<void> setPassphrase(String pw) async {
    profile.passphrase = pw;
    await devices.upsert(profile);
    await connect();
  }

  void _startPolling() {
    _poll?.cancel();
    final every = pollEvery ?? Duration(seconds: kind == TransportKind.ble ? 8 : 4);
    var n = 0;
    _poll = Timer.periodic(every, (_) {
      if (busy || _polling || state != SessionState.connected) return;
      _pollStatus();
      if (++n % 8 == 0) refreshEvents();
    });
  }

  @visibleForTesting
  static Duration? pollEvery;

  /// Unanswered polls in a row before the link counts as dead.
  static const _maxMisses = 2;
  bool _polling = false;

  /// Bluetooth can stay linked to a controller whose SIP was restarted, with
  /// nobody answering: without this the screen kept showing old values.
  Future<void> _pollStatus() async {
    _polling = true;
    final t = _transport;
    try {
      for (var misses = 0; !_disposed && t == _transport && state == SessionState.connected;) {
        try {
          await refreshStatus();
          return;
        } on TransportException {
          if (busy) return; // the command on its way reports its own error
          if (++misses < _maxMisses) continue;
          if (!_disposed && t == _transport && state == SessionState.connected) await connect();
          return;
        } catch (_) {
          return; // it answered, with an error: the link works
        }
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _closeTransport() async {
    _poll?.cancel();
    await _dropSub?.cancel();
    _dropSub = null;
    final t = _transport;
    _transport = null;
    if (t != null) {
      try {
        await t.close();
      } catch (_) {}
      if (t.kind == TransportKind.wifi) await WifiHotspot.release();
    }
  }

  // ------------------------------------------------------------- data

  Future<void> refreshStatus() async {
    settings = await api.settings();
    stations = await api.stationStatus();
    _notify();
    unawaited(_syncClockIfIdle());
  }

  Future<void> refreshAll() async {
    settings = await api.settings();
    stations = await api.stationStatus();
    options = await api.options();
    stationInfo = await api.stationInfo();
    programs = await api.programs();
    if (hasBridge) {
      config = await api.exportConfig();
      if (!isDemo) await configs.save(profile.key, config!);
    }
    _notify();
  }

  /// Runs a write action, then refreshes. Errors are rethrown for the UI.
  Future<void> run(Future<void> Function(SipApi api) action, {bool full = false}) async {
    busy = true;
    _notify();
    try {
      await action(api);
      if (full) {
        await refreshAll();
      } else {
        await refreshStatus();
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  // ------------------------------------------------------------- events

  /// Journal entries the user has not seen yet, newest first.
  List<ControllerEvent> newEvents = [];

  /// Fetches what happened since the last entry shown on this phone.
  Future<void> refreshEvents() async {
    if (!(bridge?.hasEvents ?? false)) return;
    try {
      final page = await api.events(after: profile.lastEventId, log: profile.eventsLog);
      final known = page.log == profile.eventsLog ? profile.lastEventId : 0;
      _eventsPage = page;
      newEvents = [for (final e in page.events.reversed) if (e.id > known) e];
      _notify();
    } catch (_) {
      // Not essential: the controller keeps them for the next time.
    }
  }

  EventPage? _eventsPage;

  /// The whole journal (newest first), for the history screen.
  Future<List<ControllerEvent>> allEvents() async =>
      (await api.events(limit: 300)).events.reversed.toList();

  /// The user saw the new entries: do not show them again on this phone.
  Future<void> markEventsSeen() async {
    final page = _eventsPage;
    newEvents = [];
    _notify();
    if (page == null) return;
    profile
      ..eventsLog = page.log
      ..lastEventId = page.lastId;
    if (!isDemo) await devices.upsert(profile);
  }

  // ------------------------------------------------------------- clock

  /// A Pi without internet has no NTP: its clock (or RTC) can be off.
  static const clockTolerance = Duration(seconds: 30);

  /// How far off the controller clock was when the phone set it, once done.
  Duration? clockCorrected;
  bool clockRtcWritten = false;
  Duration _clockDrift = Duration.zero;
  bool _clockPending = false;

  Future<void> _checkClock(DateTime phoneUtc) async {
    final b = bridge;
    if (b == null || !b.canSetClock || b.clockUtc == null || isDemo) return;
    final drift = phoneUtc.difference(DateTime.fromMillisecondsSinceEpoch(b.clockUtc! * 1000, isUtc: true));
    if (drift.abs() < clockTolerance) return;
    _clockDrift = drift;
    _clockPending = true;
    await _syncClockIfIdle();
  }

  /// Sets the clock, but not while a station runs: the jump would cut it
  /// short or stretch it. Retried on every status refresh.
  Future<void> _syncClockIfIdle() async {
    if (!_clockPending || _restarting || stations.any((x) => x.state == StationState.on)) return;
    _clockPending = false;
    try {
      clockRtcWritten = await api.setClock(DateTime.now());
      clockCorrected = _clockDrift;
      _notify();
    } catch (_) {
      // Not fatal (e.g. SIP not running as root); the user still sees the controller time.
    }
  }

  // ------------------------------------------------------------- SIP update

  PackageStage packageStage = PackageStage.idle;
  double packageProgress = 0;
  String packageError = '';
  String packageVersion = '';

  /// Version the controller ran before the last package install.
  String packageFrom = '';
  bool _restarting = false;

  /// Uploads [pkg] (resuming if the link dropped), installs it and waits for
  /// SIP to come back with the new version.
  Future<void> installPackage(FirmwarePackage pkg) async {
    if (busy || _api == null) return;
    busy = true;
    _poll?.cancel();
    packageStage = PackageStage.uploading;
    packageVersion = pkg.version;
    packageFrom = bridge?.firmware ?? '';
    packageProgress = 0;
    packageError = '';
    _notify();
    try {
      final bytes = await File(pkg.path).readAsBytes();
      // Requests travel whole over BLE (max 256 KB, base64 adds a third).
      final chunk = kind == TransportKind.ble ? 24 * 1024 : 192 * 1024;
      var got = await api.updateBegin(pkg.version, bytes.length, pkg.sha256);
      var retries = 0;
      while (got < bytes.length) {
        try {
          got = await api.updateChunk(got, bytes.sublist(got, math.min(got + chunk, bytes.length)));
          retries = 0;
        } on SipUploadOffset catch (e) {
          got = e.received;
        } on TransportException {
          if (++retries > 3) rethrow;
          await Future<void>.delayed(const Duration(seconds: 2));
          got = await api.updateBegin(pkg.version, bytes.length, pkg.sha256);
        }
        packageProgress = got / bytes.length;
        _notify();
      }
      packageStage = PackageStage.installing;
      _notify();
      _restarting = true;
      try {
        await api.updateApply();
      } on TransportException {
        // The answer can be lost when SIP restarts at once; the version check below decides.
      }
      packageStage = PackageStage.restarting;
      _notify();
      await _awaitRestart(pkg.version);
      packageStage = PackageStage.done;
    } catch (e) {
      packageStage = PackageStage.failed;
      packageError = '$e';
    } finally {
      _restarting = false;
      busy = false;
      if (state == SessionState.connecting) {
        state = SessionState.failed;
        error ??= TimeoutException('restart');
      }
      if (state == SessionState.connected) _startPolling();
      _notify();
    }
  }

  Future<void> _awaitRestart(String version) async {
    await Future<void>.delayed(restartGrace);
    final deadline = DateTime.now().add(const Duration(minutes: 3));
    while (!_disposed && DateTime.now().isBefore(deadline)) {
      await connect();
      if (state == SessionState.connected) {
        final now = bridge?.firmware ?? '';
        if (UpdateService.compare(now, version) < 0) {
          throw SipApiException('the controller still runs $now');
        }
        return;
      }
      await Future<void>.delayed(const Duration(seconds: 5));
    }
    throw TimeoutException('restart');
  }

  /// Time SIP needs to go down before reconnecting makes sense.
  @visibleForTesting
  static Duration restartGrace = const Duration(seconds: 8);

  /// What SIP versions after [from] up to [to] changed: from the controller
  /// when it serves its history, plus [fallback] (the copy downloaded with the
  /// package) for anything it lacks.
  Future<Changelog> changelog(String from, String to, {Changelog fallback = Changelog.empty}) async {
    var log = Changelog.empty;
    if (bridge?.hasChangelog ?? false) {
      try {
        log = await api.changelog(since: from, until: to);
      } catch (_) {}
    }
    return log.merge(fallback.between(from, to));
  }

  void dismissPackageResult() {
    packageStage = PackageStage.idle;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _closeTransport();
    super.dispose();
  }
}
