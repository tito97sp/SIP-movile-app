import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/model/device_profile.dart';
import '../core/storage/config_store.dart';
import '../core/storage/device_store.dart';

/// The list of saved controllers.
class DevicesModel extends ChangeNotifier {
  DevicesModel(this._store, this.configs);

  final DeviceStore _store;
  final ConfigStore configs;
  List<DeviceProfile> _devices = [];
  bool loaded = false;

  List<DeviceProfile> get devices => List.unmodifiable(_devices);

  Future<void> load() async {
    _devices = await _store.load();
    loaded = true;
    notifyListeners();
  }

  static String newKey() {
    final r = Random.secure();
    return List.generate(12, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  /// Existing profile for the same bridge (re-scanned label), if any.
  DeviceProfile? findByDeviceId(String deviceId) => deviceId.isEmpty
      ? null
      : _devices.where((d) => d.deviceId == deviceId).firstOrNull;

  Future<void> upsert(DeviceProfile p) async {
    final i = _devices.indexWhere((d) => d.key == p.key);
    if (i >= 0) {
      _devices[i] = p;
    } else {
      _devices.add(p);
    }
    await _store.saveAll(_devices);
    notifyListeners();
  }

  Future<void> remove(DeviceProfile p) async {
    _devices.removeWhere((d) => d.key == p.key);
    await _store.saveAll(_devices);
    await _store.deleteSecrets(p.key);
    await configs.delete(p.key);
    notifyListeners();
  }
}
