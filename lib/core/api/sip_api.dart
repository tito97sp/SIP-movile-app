import 'dart:convert';

import '../model/controller_event.dart';
import '../model/controller_models.dart';
import '../model/program.dart';
import '../transport/transport.dart';
import '../update/changelog.dart';

class SipAuthException implements Exception {
  const SipAuthException();
  @override
  String toString() => 'SipAuthException';
}

class SipApiException implements Exception {
  const SipApiException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => 'SipApiException($status, $message)';
}

/// The controller has a different part of the upload than the phone sent.
class SipUploadOffset implements Exception {
  const SipUploadOffset(this.received);
  final int received;
}

/// Identity returned by `/api/v1/info` (mobile_bridge plugin).
class BridgeInfo {
  BridgeInfo(Map<String, dynamic> j)
      : id = '${j['id'] ?? ''}',
        name = '${j['name'] ?? ''}',
        firmware = '${j['fwv'] ?? ''}',
        api = (j['api'] as num?)?.toInt() ?? 0,
        passphraseRequired = (j['upas'] as num?)?.toInt() == 1,
        features = [for (final f in (j['features'] as List? ?? const [])) '$f'],
        clockUtc = ((j['clock'] as Map?)?['utc'] as num?)?.toInt(),
        hasRtc = (j['clock'] as Map?)?['rtc'] == true;

  final String id;
  final String name;
  final String firmware;
  final int api;
  final bool passphraseRequired;
  final List<String> features;

  /// Controller clock (seconds since 1970, UTC) when it answered, if reported.
  final int? clockUtc;
  final bool hasRtc;

  bool get canSetClock => features.contains('time_sync');
  bool get canInstallPackage => features.contains('package_update');
  bool get hasEvents => features.contains('events');
  bool get hasChangelog => features.contains('changelog');
}

/// Typed access to SIP over any [SipTransport].
///
/// Reads use the JSON endpoints of SIP's `mobile_app` plugin (`/jc`, `/jn`,
/// `/jo`, `/jp`) and `/api/*`; writes use SIP's own web endpoints (`/cv`,
/// `/sn`, `/cr`, `/cp`, ...) which answer with a redirect on success; options
/// and station settings use the bridge's safe partial import (`/api/v1/config`).
class SipApi {
  SipApi(this.transport, {this.passphrase = ''});

  final SipTransport transport;
  String passphrase;

  Future<SipResponse> _call(String path,
      {Map<String, String> query = const {}, String method = 'GET', String? body, String? contentType}) async {
    final q = {...query, if (passphrase.isNotEmpty) 'pw': passphrase};
    final res = await transport.send(
        SipRequest(path, method: method, query: q, body: body, contentType: contentType));
    if (res.isLoginRequired) throw const SipAuthException();
    return res;
  }

  Future<dynamic> _json(String path, {Map<String, String> query = const {}}) async {
    final res = await _call(path, query: query);
    if (res.status != 200) throw SipApiException('HTTP ${res.status} on $path', res.status);
    try {
      return jsonDecode(res.body);
    } on FormatException {
      throw SipApiException('Invalid JSON from $path', res.status);
    }
  }

  /// Write endpoints redirect on success; a 200 carries an error text.
  Future<void> _action(String path, Map<String, String> query) async {
    final res = await _call(path, query: query);
    if (res.isRedirect) return;
    if (res.status == 200 && res.body.trim().isEmpty) return;
    throw SipApiException(_stripHtml(res.body), res.status);
  }

  static String _stripHtml(String s) =>
      s.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  // ---------------------------------------------------------------- reads

  /// Null when the bridge plugin is not installed (older SIP).
  Future<BridgeInfo?> info() async {
    final res = await _call('/api/v1/info');
    if (res.status == 404) return null;
    return BridgeInfo(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<ControllerSettings> settings() async =>
      ControllerSettings(await _json('/jc') as Map<String, dynamic>);

  Future<List<StationStatus>> stationStatus() async =>
      StationStatus.listFrom(await _json('/api/status') as List<dynamic>);

  Future<ControllerOptions> options() async =>
      ControllerOptions(await _json('/jo') as Map<String, dynamic>);

  Future<StationInfo> stationInfo() async =>
      StationInfo(await _json('/jn') as Map<String, dynamic>);

  Future<List<Program>> programs() async {
    final j = await _json('/jp') as Map<String, dynamic>;
    return [for (final p in (j['pd'] as List? ?? const [])) Program(p as Map<String, dynamic>)];
  }

  Future<List<LogEntry>> log(DateTime day) async {
    final d = '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    final j = await _json('/api/log', query: {'date': d}) as List<dynamic>;
    return [for (final e in j) LogEntry(e as Map<String, dynamic>)];
  }

  /// What each SIP version changed, newest first: versions after [since] up to [until].
  Future<Changelog> changelog({String since = '', String until = ''}) async => Changelog.fromJson(
      await _json('/api/v1/changelog', query: {'since': since, 'until': until}) as Map<String, dynamic>);

  /// Journal entries after [after]; all of them when the journal is not [log] any more.
  Future<EventPage> events({int after = 0, String log = '', int limit = 100}) async => EventPage(
      await _json('/api/v1/events', query: {'after': '$after', 'log': log, 'limit': '$limit'})
          as Map<String, dynamic>);

  Future<ConfigSnapshot> exportConfig() async =>
      ConfigSnapshot(await _json('/api/v1/config') as Map<String, dynamic>);

  // ---------------------------------------------------------------- writes

  Future<void> setSystemEnabled(bool on) => _action('/cv', {'en': on ? '1' : '0'});
  Future<void> setManualMode(bool on) => _action('/cv', {'mm': on ? '1' : '0'});

  /// [hours] = 0 cancels the rain delay.
  Future<void> setRainDelay(int hours) => _action('/cv', {'rd': '$hours'});
  Future<void> stopAll() => _action('/cv', {'rsn': '1'});

  /// Manual mode only. [sid] is 0-based; [seconds] = 0 runs until stopped.
  Future<void> setStation(int sid, bool on, {int seconds = 0}) => _action('/sn', {
        'sid': '${sid + 1}',
        'set_to': on ? '1' : '0',
        if (on) 'set_time': '$seconds',
      });

  /// Durations in seconds per station (0 = skip).
  Future<void> runOnce(List<int> durations) =>
      _action('/cr', {'t': jsonEncode(durations)});

  /// [index] = -1 adds a new program.
  Future<void> saveProgram(int index, Program p, {required int daysSinceEpoch}) =>
      _action('/cp', {'pid': '$index', 'v': jsonEncode(p.toChangeProgramJson(daysSinceEpoch))});

  Future<void> deleteProgram(int index) => _action('/dp', {'pid': '$index'});
  Future<void> enableProgram(int index, bool on) =>
      _action('/ep', {'pid': '$index', 'enable': on ? '1' : '0'});
  Future<void> runProgram(int index) => _action('/rp', {'pid': '$index'});
  Future<void> clearLog() => _action('/cl', {});

  /// Applies a (partial) configuration document atomically on the controller.
  /// Returns the controller's configuration after the change.
  Future<ConfigSnapshot?> importConfig(Map<String, dynamic> document, {bool dryRun = false}) async {
    final res = await _call('/api/v1/config',
        method: 'POST',
        query: {if (dryRun) 'dry_run': '1'},
        body: jsonEncode(document),
        contentType: 'application/json');
    final j = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.status != 200 || j['ok'] != true) {
      final errs = (j['errors'] as List?)?.join('\n') ?? 'HTTP ${res.status}';
      throw SipApiException(errs, res.status);
    }
    final cfg = j['config'];
    return cfg is Map<String, dynamic> ? ConfigSnapshot(cfg) : null;
  }

  // ------------------------------------------------- clock and SIP updates

  Future<Map<String, dynamic>> _post(String path, {Map<String, String> query = const {}, required String body,
      String contentType = 'application/json'}) async {
    final res = await _call(path, method: 'POST', query: query, body: body, contentType: contentType);
    Map<String, dynamic> j;
    try {
      j = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw SipApiException('HTTP ${res.status} on $path', res.status);
    }
    if (res.status != 200 || j['ok'] != true) {
      if (res.status == 409 && j['received'] is num) throw SipUploadOffset((j['received'] as num).toInt());
      throw SipApiException('${j['error'] ?? 'HTTP ${res.status}'}', res.status);
    }
    return j;
  }

  /// Sets the controller's clock (and its RTC, if it has one). Returns whether the RTC was written.
  Future<bool> setClock(DateTime now) async {
    final j = await _post('/api/v1/time', body: jsonEncode({'utc': now.millisecondsSinceEpoch ~/ 1000}));
    return j['rtc'] == true;
  }

  /// Starts (or resumes) a package upload. Returns the bytes the controller already has.
  Future<int> updateBegin(String version, int size, String sha256) async {
    final j = await _post('/api/v1/update/begin',
        body: jsonEncode({'version': version, 'size': size, 'sha256': sha256}));
    return (j['received'] as num).toInt();
  }

  Future<int> updateChunk(int offset, List<int> bytes) async {
    final j = await _post('/api/v1/update/chunk',
        query: {'offset': '$offset'}, body: base64Encode(bytes), contentType: 'text/plain');
    return (j['received'] as num).toInt();
  }

  /// Verifies and installs the uploaded package; SIP restarts right after answering.
  Future<String> updateApply() async {
    final j = await _post('/api/v1/update/apply', body: '{}');
    return '${j['version'] ?? ''}';
  }

  /// Changes the SIP passphrase (needs the current one).
  Future<void> changePassphrase(String current, String next) async {
    final res = await transport.send(SipRequest('/sp', query: {'pw': current, 'npw': next, 'cpw': next}));
    final r = (jsonDecode(res.body) as Map<String, dynamic>)['result'];
    if (r == 2) throw const SipAuthException();
    if (r != 1) throw SipApiException('passphrase change rejected ($r)');
    passphrase = next;
  }
}
