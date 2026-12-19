import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'changelog.dart';
import 'update_service.dart';

/// A SIP release package for the Raspberry Pi (`sip-X.Y.Z.tar.gz`).
class FirmwarePackage {
  const FirmwarePackage({
    required this.version,
    required this.sha256,
    required this.size,
    this.url = '',
    this.notes = '',
    this.path = '',
    this.changelogUrl = '',
  });

  final String version;
  final String sha256;
  final int size;

  /// Download address (GitHub release asset).
  final String url;
  final String notes;

  /// Local file once downloaded.
  final String path;

  /// `changelog.json` of the release ('' on releases made before it existed).
  final String changelogUrl;

  FirmwarePackage withPath(String p) => FirmwarePackage(
      version: version, sha256: sha256, size: size, url: url, notes: notes, path: p, changelogUrl: changelogUrl);

  Map<String, dynamic> toJson() => {
        'version': version,
        'sha256': sha256,
        'size': size,
        'url': url,
        'notes': notes,
        'path': path,
        'changelogUrl': changelogUrl,
      };

  factory FirmwarePackage.fromJson(Map<String, dynamic> j) => FirmwarePackage(
        version: '${j['version'] ?? ''}',
        sha256: '${j['sha256'] ?? ''}',
        size: (j['size'] as num?)?.toInt() ?? 0,
        url: '${j['url'] ?? ''}',
        notes: '${j['notes'] ?? ''}',
        path: '${j['path'] ?? ''}',
        changelogUrl: '${j['changelogUrl'] ?? ''}',
      );
}

/// Finds the latest SIP release on GitHub and keeps one downloaded package on
/// the phone, to install it later on controllers that have no internet.
class FirmwareService {
  FirmwareService({http.Client? client, this.repo = defaultRepo, Future<Directory> Function()? dir})
      : _client = client ?? http.Client(),
        _dir = dir ?? _defaultDir;

  static const defaultRepo = String.fromEnvironment('FIRMWARE_REPO', defaultValue: 'tito97sp/SIP');

  final http.Client _client;
  final String repo;
  final Future<Directory> Function() _dir;

  static Future<Directory> _defaultDir() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/firmware');

  /// Latest published package, or null when there is none.
  /// Throws on network errors (normal in the field).
  Future<FirmwarePackage?> latest() async {
    final res = await _client.get(
      Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
      headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'sip-mobile-app', 'Cache-Control': 'no-cache'},
    ).timeout(const Duration(seconds: 10));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw http.ClientException('HTTP ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final assets = (j['assets'] as List? ?? const []).cast<Map<String, dynamic>>();
    final pkg = assets.where((a) => RegExp(r'^sip-.*\.tar\.gz$').hasMatch('${a['name']}')).firstOrNull;
    if (pkg == null) return null;
    final digest = '${pkg['digest'] ?? ''}';
    return FirmwarePackage(
      version: UpdateService.normalize('${j['tag_name'] ?? ''}'),
      url: '${pkg['browser_download_url']}',
      notes: '${j['body'] ?? ''}',
      sha256: digest.startsWith('sha256:') ? digest.substring(7) : '',
      size: (pkg['size'] as num?)?.toInt() ?? 0,
      changelogUrl: changelogAssetUrl(j),
    );
  }

  /// Downloads [p], checks its size and checksum and makes it the stored
  /// package (the previous one is deleted).
  Future<FirmwarePackage> download(FirmwarePackage p, {void Function(double)? onProgress}) async {
    final dir = await _dir();
    await dir.create(recursive: true);
    final file = File('${dir.path}/sip-${p.version}.tar.gz');
    final req = http.Request('GET', Uri.parse(p.url))..headers['User-Agent'] = 'sip-mobile-app';
    final res = await _client.send(req).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw http.ClientException('HTTP ${res.statusCode}');
    final total = res.contentLength ?? p.size;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in res.stream.timeout(const Duration(seconds: 30))) {
      bytes.add(chunk);
      if (total > 0) onProgress?.call(bytes.length / total);
    }
    final data = bytes.takeBytes();
    final sum = sha256.convert(data).toString();
    if (p.sha256.isNotEmpty && sum != p.sha256.toLowerCase()) {
      throw const FormatException('checksum mismatch');
    }
    await file.writeAsBytes(data, flush: true);
    // The history travels with the package, to tell on a controller without
    // internet what the update brings. Optional: older releases have none.
    try {
      final log = await fetchChangelog(_client, p.changelogUrl);
      if (!log.isEmpty) await File('${dir.path}/changelog.json').writeAsString(jsonEncode(log.toJson()));
    } catch (_) {}
    final stored = FirmwarePackage(
        version: p.version,
        sha256: sum,
        size: data.length,
        url: p.url,
        notes: p.notes,
        path: file.path,
        changelogUrl: p.changelogUrl);
    await File('${dir.path}/package.json').writeAsString(jsonEncode(stored.toJson()));
    await for (final f in dir.list()) {
      if (f is File && f.path != file.path && f.path.endsWith('.tar.gz')) await f.delete();
    }
    return stored;
  }

  /// SIP's release history downloaded with the stored package.
  Future<Changelog> storedChangelog() async {
    try {
      final dir = await _dir();
      return Changelog.parse(await File('${dir.path}/changelog.json').readAsString());
    } catch (_) {
      return Changelog.empty;
    }
  }

  /// The package kept on the phone, if its file is still there.
  Future<FirmwarePackage?> stored() async {
    try {
      final dir = await _dir();
      final p = FirmwarePackage.fromJson(
          jsonDecode(await File('${dir.path}/package.json').readAsString()) as Map<String, dynamic>);
      return await File(p.path).exists() ? p : null;
    } catch (_) {
      return null;
    }
  }
}
