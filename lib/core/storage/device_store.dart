import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../model/device_profile.dart';

/// Persists the controller list. Non-secret fields go to shared preferences;
/// PIN, Wi-Fi password and SIP passphrase go to the platform keystore.
class DeviceStore {
  DeviceStore({FlutterSecureStorage? secure}) : _secure = secure ?? const FlutterSecureStorage();

  static const _listKey = 'devices.v1';
  final FlutterSecureStorage _secure;

  Future<List<DeviceProfile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_listKey);
    if (raw == null) return [];
    final list = [
      for (final j in jsonDecode(raw) as List) DeviceProfile.fromJson(j as Map<String, dynamic>),
    ];
    for (final d in list) {
      final s = await _secure.read(key: 'secret.${d.key}');
      if (s != null) {
        final j = jsonDecode(s) as Map<String, dynamic>;
        d.pin = j['pin'] as String? ?? '';
        d.wifiPassword = j['psk'] as String? ?? '';
        d.passphrase = j['pw'] as String? ?? '';
      }
    }
    return list;
  }

  Future<void> saveAll(List<DeviceProfile> devices) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_listKey, jsonEncode([for (final d in devices) d.toJson()]));
    for (final d in devices) {
      await _secure.write(
          key: 'secret.${d.key}',
          value: jsonEncode({'pin': d.pin, 'psk': d.wifiPassword, 'pw': d.passphrase}));
    }
  }

  Future<void> deleteSecrets(String key) => _secure.delete(key: 'secret.$key');
}
