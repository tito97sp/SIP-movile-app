import 'dart:async';
import 'dart:convert';

import 'package:sip_mobile/core/transport/transport.dart';

/// In-memory imitation of a SIP controller with the mobile_bridge plugin.
class FakeSip implements SipTransport {
  FakeSip({this.passphrase = '', this.bridge = true});

  final String passphrase;
  final bool bridge;
  final requests = <SipRequest>[];
  final _drop = StreamController<void>.broadcast();
  bool connected = false;

  /// Optional per-station overrides for /api/status (screenshots).
  Map<int, Map<String, dynamic>> statusOverride = {};
  int en = 1, mm = 0, rd = 0, nbrd = 1;
  List<Map<String, dynamic>> pd = [];
  List<String> names = List.generate(8, (i) => 'Zone ${i + 1}');
  Map<String, dynamic> options = {'name': 'Farm', 'nbrd': 1, 'idd': 0, 'wl': 100, 'mas': 0, 'upas': 0};
  static const devt = 20000 * 86400 + 6 * 3600;

  /// Records of /api/log; null = one manual watering on any day.
  List<Map<String, dynamic>>? log;

  /// Firmware version, clock and the package/time API of newer bridges.
  String fwv = '5.1';
  bool updateApi = false;
  int? clockUtc;
  int? clockSetTo;
  final upload = <int>[];
  String? uploadSha;
  int applied = 0;

  /// Event journal (/api/v1/events); null = older bridge without it.
  List<Map<String, dynamic>>? events;
  String eventsLog = 'L1';

  /// /api/v1/changelog answer; null = older bridge without it.
  Map<String, dynamic>? changelog;

  /// Runs before a request is answered: to hold it back or make it fail.
  Future<void> Function(SipRequest r)? before;

  /// Version reported after an install ("restart").
  String fwvAfterApply = '';

  @override
  TransportKind get kind => TransportKind.wifi;
  @override
  Stream<void> get onDisconnected => _drop.stream;
  void dropLink() => _drop.add(null);

  /// SIP was restarted: nobody answers on this link until the app reconnects.
  bool stale = false;
  int connects = 0;

  @override
  Future<void> connect() async {
    connected = true;
    stale = false;
    connects++;
  }

  @override
  Future<void> close() async => connected = false;

  SipResponse _json(Object o) => SipResponse(200, jsonEncode(o), contentType: 'application/json');
  static const _home = SipResponse(303, '', location: '/');

  @override
  Future<SipResponse> send(SipRequest r) async {
    if (stale) throw const TransportException(TransportError.timeout);
    requests.add(r);
    await before?.call(r);
    final q = r.query;
    if (r.path == '/api/v1/info') {
      return bridge
          ? _json({
              'api': 1, 'id': 'abc123', 'name': 'Farm', 'fwv': fwv, 'upas': 0,
              'features': [
                'config_export',
                if (updateApi) ...['time_sync', 'package_update'],
                if (events != null) 'events',
                if (changelog != null) 'changelog',
              ],
              if (clockUtc != null) 'clock': {'utc': clockUtc, 'utc_offset': 3600, 'rtc': true},
            })
          : const SipResponse(404, '');
    }
    if (passphrase.isNotEmpty && q['pw'] != passphrase) {
      return q.containsKey('pw') ? const SipResponse(401, '') : const SipResponse(303, '', location: '/login');
    }
    switch (r.path) {
      case '/jc':
        return _json({'devt': devt, 'nbrd': nbrd, 'en': en, 'rd': rd, 'rdst': 0, 'rs': 0, 'mm': mm,
          'loc': '', 'sbits': [0], 'ps': List.filled(8, [0, 0]), 'ct': '45', 'tu': 'C'});
      case '/api/status':
        return _json([
          {'systemName': 'Farm'},
          for (var i = 0; i < 8; i++)
            {'station': i, 'status': 'off', 'reason': '', 'master': 0, 'programName': '', 'remaining': 0, 'name': names[i],
             ...?statusOverride[i]},
        ]);
      case '/jo':
        return _json({'fwv': '5.1-SIP', 'seq': 1, 'mas': 0, 'wl': 100, 'upas': 0, 'lg': 1});
      case '/jn':
        return _json({'snames': names, 'ignore_rain': [0], 'masop': [0], 'stn_dis': [0], 'maxlen': 32});
      case '/jp':
        return _json({'nprogs': pd.length, 'pd': pd});
      case '/api/log':
        if (log case final log?) return _json([for (final e in log) if (e['date'] == q['date']) e]);
        return _json([{'program': 'Manual', 'station': 2, 'duration': '05:00', 'start': '06:00:00', 'date': q['date']}]);
      case '/api/v1/config':
        if (r.method == 'POST') {
          final doc = jsonDecode(r.body!) as Map<String, dynamic>;
          final opts = doc['options'] as Map<String, dynamic>?;
          if (opts != null && opts['wl'] is! int && opts.containsKey('wl')) {
            return SipResponse(400, jsonEncode({'ok': false, 'errors': ['options.wl: integer required']}));
          }
          if (q['dry_run'] == '1') return _json({'ok': true, 'dry_run': true});
          if (opts != null) options.addAll(opts);
          if (doc['stations']?['names'] != null) names = List<String>.from(doc['stations']['names']);
          if (doc['programs'] != null) pd = List<Map<String, dynamic>>.from(doc['programs']);
          return _json({'ok': true, 'applied': [], 'config': _config()});
        }
        return _json(_config());
      case '/cv':
        if (q['en'] != null) en = int.parse(q['en']!);
        if (q['mm'] != null) mm = int.parse(q['mm']!);
        if (q['rd'] != null) rd = int.parse(q['rd']!);
        return _home;
      case '/sn':
        return mm == 1 ? _home : const SipResponse(200, 'Manual mode not active.');
      case '/cp':
        final v = jsonDecode(q['v']!) as Map<String, dynamic>;
        if (v['type'] == 'interval') {
          v['day_mask'] = (devt ~/ 86400 + (v['day_mask'] as int)) % (v['interval_base_day'] as int);
        }
        final pid = int.parse(q['pid']!);
        pid == -1 ? pd.add(v) : pd[pid] = v;
        return const SipResponse(303, '', location: '/vp');
      case '/dp':
        pd.removeAt(int.parse(q['pid']!));
        return const SipResponse(303, '', location: '/vp');
      case '/cr':
      case '/rp':
      case '/ep':
      case '/cl':
        return _home;
      case '/sp':
        return _json({'result': q['pw'] == passphrase ? 1 : 2});
      case '/api/v1/events' when events != null:
        final after = q['log'] == eventsLog ? int.parse(q['after'] ?? '0') : 0;
        return _json({
          'log': eventsLog,
          'last_id': events!.isEmpty ? 0 : events!.last['id'],
          'events': [for (final e in events!) if ((e['id'] as int) > after) e],
        });
      case '/api/v1/changelog' when changelog != null:
        return _json({'ok': true, 'version': fwv, ...changelog!});
      case '/api/v1/time' when updateApi:
        clockSetTo = (jsonDecode(r.body!) as Map<String, dynamic>)['utc'] as int;
        clockUtc = clockSetTo;
        return _json({'ok': true, 'rtc': true});
      case '/api/v1/update/begin' when updateApi:
        final j = jsonDecode(r.body!) as Map<String, dynamic>;
        if (j['sha256'] != uploadSha) upload.clear();
        uploadSha = j['sha256'] as String;
        return _json({'ok': true, 'received': upload.length});
      case '/api/v1/update/chunk' when updateApi:
        if (int.parse(q['offset']!) != upload.length) {
          return SipResponse(409, jsonEncode({'ok': false, 'error': 'offset mismatch', 'received': upload.length}));
        }
        upload.addAll(base64Decode(r.body!));
        return _json({'ok': true, 'received': upload.length});
      case '/api/v1/update/apply' when updateApi:
        applied++;
        fwv = fwvAfterApply;
        return _json({'ok': true, 'version': fwv, 'restarting': true});
    }
    return const SipResponse(404, 'not found');
  }

  Map<String, dynamic> _config() => {
        'format': 'sip-config', 'version': 1, 'exported_at': devt, 'dse': devt ~/ 86400,
        'device': {'id': 'abc123', 'name': options['name']},
        'options': options,
        'stations': {'names': names, 'ir': [0], 'iw': [0], 'mo': [0], 'show': [255]},
        'programs': pd,
      };
}
