import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/api/sip_api.dart';
import '../core/model/controller_models.dart';
import '../core/model/device_profile.dart';
import '../core/model/program.dart';
import '../core/storage/config_store.dart';
import '../core/transport/ble_transport.dart';
import '../core/transport/http_transport.dart';
import '../core/transport/transport.dart';
import '../core/transport/wifi_hotspot.dart';
import 'devices_model.dart';

enum SessionState { connecting, connected, failed, disconnected }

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
      await refreshAll();
      profile.lastTransport = kind;
      if (bridge != null && profile.deviceId.isEmpty) profile.deviceId = bridge!.id;
      if (!isDemo) await devices.upsert(profile);
      state = SessionState.connected;
      _startPolling();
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
    final every = kind == TransportKind.ble ? const Duration(seconds: 8) : const Duration(seconds: 4);
    _poll = Timer.periodic(every, (_) {
      if (!busy && state == SessionState.connected) refreshStatus(silent: true);
    });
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

  Future<void> refreshStatus({bool silent = false}) async {
    try {
      settings = await api.settings();
      stations = await api.stationStatus();
      _notify();
    } catch (e) {
      if (!silent) rethrow;
    }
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

  @override
  void dispose() {
    _disposed = true;
    _closeTransport();
    super.dispose();
  }
}
