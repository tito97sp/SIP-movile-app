import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/model/device_profile.dart';
import '../core/transport/transport.dart';
import 'controller_session.dart';

class _Entry {
  _Entry(this.session);
  final ControllerSession session;
  int screens = 0;
  late final VoidCallback listener;
}

/// How an update that finished in the background went.
typedef UpdateResult = ({String version, String error});

/// Owns the live controller sessions, so that an update goes on when the user
/// leaves the controller's screen. Any other session ends with its screen.
class ActiveSessions extends ChangeNotifier {
  final _live = <_Entry>[];
  final _results = <String, UpdateResult>{};
  bool _disposed = false;

  /// Session updating the controller [key], if any.
  ControllerSession? updating(String key) => _updating(key)?.session;

  _Entry? _updating(String key) =>
      _live.where((e) => e.session.profile.key == key && e.session.updating).firstOrNull;

  /// Result of the last background update of [key], until it is opened or dismissed.
  UpdateResult? result(String key) => _results[key];

  void dismissResult(String key) {
    if (_results.remove(key) != null) notifyListeners();
  }

  /// Another controller being updated over Wi-Fi: the phone can only be on one
  /// hotspot, so opening [device] over Wi-Fi would cut that update.
  DeviceProfile? wifiTakenBy(DeviceProfile device, TransportKind kind) => kind != TransportKind.wifi
      ? null
      : _live
          .map((e) => e.session)
          .where((s) => s.updating && s.kind == TransportKind.wifi && s.profile.key != device.key)
          .firstOrNull
          ?.profile;

  /// The session for a screen of [key]: the one updating it, or a new one.
  /// Every call needs its [detach].
  ControllerSession attach(String key, ControllerSession Function() create) {
    _results.remove(key);
    var entry = _updating(key);
    if (entry == null) {
      final e = entry = _Entry(create());
      e.listener = () => _changed(e);
      e.session.addListener(e.listener);
      _live.add(e);
      unawaited(e.session.connect());
    }
    entry.screens++;
    scheduleMicrotask(_notify); // called while building
    return entry.session;
  }

  /// The screen is gone: ends the session, unless it is updating.
  void detach(ControllerSession session) {
    final entry = _live.firstWhere((e) => e.session == session);
    if (--entry.screens > 0) return;
    if (!session.updating) _end(entry);
    scheduleMicrotask(_notify);
  }

  void _changed(_Entry e) {
    if (e.screens > 0) return;
    if (e.session.updating) {
      _notify();
      return;
    }
    // Not from inside its own notification.
    scheduleMicrotask(() {
      if (_disposed || e.screens > 0 || !_live.contains(e)) return;
      final s = e.session;
      _results[s.profile.key] = (
        version: s.bridge?.firmware ?? s.packageVersion,
        error: s.packageStage == PackageStage.failed ? s.packageError : '',
      );
      _end(e);
      _notify();
    });
  }

  void _end(_Entry e) {
    _live.remove(e);
    e.session.removeListener(e.listener);
    e.session.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final e in [..._live]) {
      _end(e);
    }
    super.dispose();
  }
}
