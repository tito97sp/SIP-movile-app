import 'dart:convert';

import 'package:http/http.dart' as http;

import 'changelog.dart';

/// A published app release (GitHub "latest release" with an APK attached).
class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.apkUrl,
    this.notes = '',
    this.sha256,
    this.size = 0,
    this.changelogUrl = '',
  });

  final String version;
  final String apkUrl;
  final String notes;

  /// Hex digest published by GitHub for the asset, when available.
  final String? sha256;
  final int size;

  /// `changelog.json` attached to the release ('' on older releases).
  final String changelogUrl;
}

/// URL of the `changelog.json` asset of a GitHub release ('' when absent).
String changelogAssetUrl(Map<String, dynamic> release) {
  final assets = (release['assets'] as List? ?? const []).cast<Map<String, dynamic>>();
  final a = assets.where((a) => a['name'] == 'changelog.json').firstOrNull;
  return a == null ? '' : '${a['browser_download_url']}';
}

/// Downloads a release's `changelog.json`; [Changelog.empty] when there is
/// none. Throws on network errors.
Future<Changelog> fetchChangelog(http.Client client, String url) async {
  if (url.isEmpty) return Changelog.empty;
  final res = await client.get(Uri.parse(url), headers: {'User-Agent': 'sip-mobile-app'})
      .timeout(const Duration(seconds: 10));
  if (res.statusCode != 200) throw http.ClientException('HTTP ${res.statusCode}');
  return Changelog.parse(utf8.decode(res.bodyBytes));
}

/// Looks for a newer APK in the repository's GitHub releases.
///
/// Releases are created by CI when a `vX.Y.Z` tag is pushed (see
/// .github/workflows/build.yml). The repository (or the one set with
/// `--dart-define=UPDATE_REPO=owner/name`) must be public: the app has no
/// credentials, on purpose.
class UpdateService {
  UpdateService({http.Client? client, this.repo = defaultRepo}) : _client = client ?? http.Client();

  static const defaultRepo = String.fromEnvironment('UPDATE_REPO', defaultValue: 'tito97sp/SIP-movile-app');

  final http.Client _client;
  final String repo;

  /// Latest release with an APK, or null if there is none.
  /// Throws on network errors (no internet is the normal case in the field).
  Future<ReleaseInfo?> latest() async {
    final res = await _client.get(
      Uri.parse('https://api.github.com/repos/$repo/releases/latest'),
      headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'sip-mobile-app', 'Cache-Control': 'no-cache'},
    ).timeout(const Duration(seconds: 10));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) throw http.ClientException('HTTP ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final assets = (j['assets'] as List? ?? const []).cast<Map<String, dynamic>>();
    final apk = assets.where((a) => '${a['name']}'.toLowerCase().endsWith('.apk')).firstOrNull;
    if (apk == null) return null;
    final digest = apk['digest'] as String?;
    return ReleaseInfo(
      version: normalize('${j['tag_name'] ?? ''}'),
      apkUrl: '${apk['browser_download_url']}',
      notes: '${j['body'] ?? ''}',
      sha256: digest != null && digest.startsWith('sha256:') ? digest.substring(7) : null,
      size: (apk['size'] as num?)?.toInt() ?? 0,
      changelogUrl: changelogAssetUrl(j),
    );
  }

  /// What changed up to [r] (newest first); empty when the release has no
  /// changelog.json. Throws on network errors.
  Future<Changelog> changelog(ReleaseInfo r) => fetchChangelog(_client, r.changelogUrl);

  /// "v1.2.3" → "1.2.3"; drops any "+build" suffix.
  static String normalize(String v) => v.trim().replaceFirst(RegExp('^[vV]'), '').split('+').first;

  /// Compares dotted numeric versions: negative if a is older than b, 0 if
  /// equal, positive if a is newer.
  /// Pre-release suffixes ("1.2.0-beta") sort before the plain version.
  static int compare(String a, String b) {
    List<String> parts(String v) => normalize(v).split('-');
    final pa = parts(a), pb = parts(b);
    final na = pa.first.split('.'), nb = pb.first.split('.');
    for (var i = 0; i < 3; i++) {
      final x = i < na.length ? int.tryParse(na[i]) ?? 0 : 0;
      final y = i < nb.length ? int.tryParse(nb[i]) ?? 0 : 0;
      if (x != y) return x.compareTo(y);
    }
    if (pa.length != pb.length) return pa.length == 1 ? 1 : -1;
    return pa.length == 1 ? 0 : pa[1].compareTo(pb[1]);
  }
}
