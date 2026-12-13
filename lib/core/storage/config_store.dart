import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../model/controller_models.dart';

/// Local copies of each controller's configuration.
///
/// Every successful connection refreshes the cache, so the configuration can be
/// viewed, exported and (in future releases) edited without a connection and
/// pushed later as a batch.
class ConfigStore {
  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/configs');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> _file(String deviceKey) async => File('${(await _dir()).path}/$deviceKey.json');

  Future<void> save(String deviceKey, ConfigSnapshot cfg) async {
    final f = await _file(deviceKey);
    await f.writeAsString(jsonEncode({...cfg.raw, 'cached_at': DateTime.now().toIso8601String()}));
  }

  Future<ConfigSnapshot?> load(String deviceKey) async {
    final f = await _file(deviceKey);
    if (!await f.exists()) return null;
    try {
      return ConfigSnapshot(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
    } on FormatException {
      return null;
    }
  }

  Future<void> delete(String deviceKey) async {
    final f = await _file(deviceKey);
    if (await f.exists()) await f.delete();
  }

  /// Writes a shareable backup file and returns it.
  Future<File> exportFile(ConfigSnapshot cfg) async {
    final tmp = await getTemporaryDirectory();
    final name = cfg.deviceName.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    final stamp = DateTime.now().toIso8601String().substring(0, 16).replaceAll(':', '');
    final f = File('${tmp.path}/sip-config_${name}_$stamp.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(cfg.raw));
    return f;
  }

  /// Parses a configuration file chosen by the user.
  static ConfigSnapshot? parse(String text) {
    try {
      final j = jsonDecode(text);
      if (j is! Map<String, dynamic>) return null;
      final cfg = ConfigSnapshot(j);
      return cfg.isValid ? cfg : null;
    } on FormatException {
      return null;
    }
  }
}
