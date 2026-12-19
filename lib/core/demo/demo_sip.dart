import 'dart:async';
import 'dart:convert';

import '../transport/transport.dart';

/// A simulated SIP controller (with the mobile_bridge plugin) that lives in
/// memory. Used by the app's demo mode to try every screen without hardware.
///
/// It answers the same endpoints the app uses, with SIP's own conventions
/// (303 redirects on success, error text in 200 answers, interval programs
/// stored as an absolute phase), and runs stations on the real clock.
class DemoSip implements SipTransport {
  DemoSip({DateTime Function()? clock, this.latency = const Duration(milliseconds: 150)})
      : _clock = clock ?? DateTime.now {
    _seed();
  }

  final DateTime Function() _clock;
  final Duration latency;
  final _drop = StreamController<void>.broadcast();

  // ---------------------------------------------------------------- state
  int en = 1, mm = 0, rd = 0, rdst = 0;
  Map<String, dynamic> options = {};
  Map<String, dynamic> stations = {};
  List<Map<String, dynamic>> programs = [];
  final List<Map<String, dynamic>> log = [];

  /// Scheduled or running station runs.
  final List<_Run> _runs = [];

  int get _nbrd => options['nbrd'] as int;
  int get _nst => _nbrd * 8;
  List<String> get _names => (stations['names'] as List).cast<String>();

  /// SIP keeps local time as if it were UTC.
  int get _now {
    final t = _clock();
    return t.millisecondsSinceEpoch ~/ 1000 + t.timeZoneOffset.inSeconds;
  }

  int get _dse => _now ~/ 86400;

  void _seed() {
    options = {
      'name': 'Demo', 'loc': '', 'tz': 48, 'tf': 1, 'nbrd': 1, 'seq': 1, 'sdt': 0, 'mas': 0,
      'mton': 0, 'mtoff': 0, 'wl': 100, 'lr': 100, 'urs': 0, 'rst': 1, 'lg': 1, 'idd': 0,
      'upas': 0, 'tu': 'C',
    };
    stations = {
      'names': ['Goteo olivos', 'Huerta', 'Frutales', 'Césped', 'Invernadero', 'Setos', 'Viña', 'Reserva'],
      'ir': [0], 'iw': [0], 'mo': [0], 'show': [127], // station 8 disabled
    };
    programs = [
      {'name': 'Riego mañana', 'enabled': 1, 'type': 'alldays', 'day_mask': 0x55, 'interval_base_day': 0,
       'start_min': 390, 'stop_min': 435, 'cycle_min': 0, 'duration_sec': [900], 'station_mask': [7]},
      {'name': 'Invernadero', 'enabled': 1, 'type': 'interval', 'day_mask': (_dse + 1) % 2,
       'interval_base_day': 2, 'start_min': 480, 'stop_min': 1200, 'cycle_min': 180,
       'duration_sec': [300], 'station_mask': [16]},
      {'name': 'Césped verano', 'enabled': 0, 'type': 'evendays', 'day_mask': 127, 'interval_base_day': 0,
       'start_min': 1290, 'stop_min': 1320, 'cycle_min': 0, 'duration_sec': [1200], 'station_mask': [8]},
    ];
    // Some history: yesterday and today.
    final today = _now ~/ 86400 * 86400;
    void addLog(int dayStart, int min, int sid, int secs, String prog) {
      log.add({
        'program': prog, 'station': sid, 'duration': _mmss(secs),
        'start': _hms(min * 60), 'date': _date(dayStart),
      });
    }
    for (final (d, label) in [(today - 86400, 'Riego mañana'), (today, 'Riego mañana')]) {
      addLog(d, 390, 0, 900, label);
      addLog(d, 405, 1, 900, label);
      addLog(d, 420, 2, 900, label);
    }
    addLog(today - 86400, 480, 4, 300, 'Invernadero');
    addLog(today - 86400, 660, 4, 300, 'Invernadero');
  }

  // ---------------------------------------------------------------- transport
  @override
  TransportKind get kind => TransportKind.wifi;
  @override
  Stream<void> get onDisconnected => _drop.stream;
  @override
  Future<void> connect() => Future<void>.delayed(latency * 4);
  @override
  Future<void> close() async {}

  static const _home = SipResponse(303, '', location: '/');
  static const _programsPage = SipResponse(303, '', location: '/vp');
  SipResponse _json(Object o) => SipResponse(200, jsonEncode(o), contentType: 'application/json');
  SipResponse _bad(List<String> errors) =>
      SipResponse(400, jsonEncode({'ok': false, 'errors': errors}), contentType: 'application/json');

  @override
  Future<SipResponse> send(SipRequest r) async {
    await Future<void>.delayed(latency);
    _tick();
    final q = r.query;
    int qi(String k) => int.tryParse(q[k] ?? '') ?? 0;
    switch (r.path) {
      case '/api/v1/info':
        return _json({'api': 1, 'id': 'demo', 'name': options['name'], 'fwv': 'demo', 'upas': 0,
          'nbrd': _nbrd, 'features': ['config_export', 'config_import', 'events']});
      case '/api/v1/events':
        return _json(_events(qi('after'), q['log'] ?? ''));
      case '/jc':
        return _json(_settings());
      case '/api/status':
        return _json(_status());
      case '/jo':
        return _json({'fwv': 'demo-SIP', 'tz': options['tz'], 'ext': _nbrd - 1, 'seq': options['seq'],
          'sdt': options['sdt'], 'mas': options['mas'], 'mton': options['mton'], 'mtof': options['mtoff'],
          'urs': options['urs'], 'rso': options['rst'], 'wl': options['wl'], 'upas': 0, 'reset': 0,
          'lg': options['lg']});
      case '/jn':
        return _json({'snames': _names, 'ignore_rain': stations['ir'], 'masop': stations['mo'],
          'stn_dis': [for (final b in stations['show'] as List) ~(b as int) & 255], 'maxlen': 32});
      case '/jp':
        return _json({'nprogs': programs.length, 'nboards': _nbrd, 'mnp': 9999, 'pd': programs});
      case '/api/log':
        return _json([for (final e in log.reversed) if (e['date'] == q['date']) e]);
      case '/api/v1/config':
        return r.method == 'POST' ? _import(r.body ?? '', dryRun: q['dry_run'] == '1') : _json(_config());
      case '/cv':
        if (q['rsn'] == '1') {
          _stopAll();
          return _home;
        }
        if (q['en'] == '0') _stopAll();
        if (q['en'] != null) en = qi('en');
        if (q['mm'] == '0') _runs.removeWhere((x) => x.pid == 99 && _finish(x));
        if (q['mm'] != null) mm = qi('mm');
        if (q['rd'] != null) {
          rd = qi('rd');
          rdst = rd == 0 ? 0 : _now + rd * 3600;
          if (rd > 0) _runs.removeWhere((x) => !_ignoresRain(x.sid) && _finish(x));
        }
        if (q['wl'] != null) options['wl'] = qi('wl');
        return _home;
      case '/sn':
        if (mm != 1) return const SipResponse(200, 'Manual mode not active.');
        final sid = qi('sid') - 1;
        if (sid < 0 || sid >= _nst) return SipResponse(200, 'Station ${sid + 1} not found.');
        _runs.removeWhere((x) => x.sid == sid && _finish(x));
        if (q['set_to'] == '1') {
          if (options['seq'] == 1) _runs.removeWhere(_finish);
          final secs = qi('set_time');
          _runs.add(_Run(sid, 99, _now, secs > 0 ? _now + secs : null));
        }
        return _home;
      case '/cr':
        if (en == 0) return const SipResponse(200, '');
        final durations = (jsonDecode(q['t'] ?? '[]') as List).cast<num>();
        _stopAll();
        _schedule([for (var s = 0; s < durations.length; s++) (s, durations[s].toInt())], 98);
        return _home;
      case '/cp':
        final v = jsonDecode(q['v']!) as Map<String, dynamic>;
        if (v['type'] == 'interval') {
          v['day_mask'] = (_dse + (v['day_mask'] as int)) % (v['interval_base_day'] as int);
        }
        final pid = qi('pid');
        if (q['pid'] == '-1') {
          programs.add(v);
        } else {
          programs[pid] = v;
        }
        return _programsPage;
      case '/dp':
        if (q['pid'] == '-1') {
          programs.clear();
        } else {
          programs.removeAt(qi('pid'));
        }
        return _programsPage;
      case '/ep':
        programs[qi('pid')]['enabled'] = qi('enable');
        return _programsPage;
      case '/rp':
        final p = programs[qi('pid')];
        final mask = (p['station_mask'] as List).cast<int>();
        final durs = (p['duration_sec'] as List).cast<int>();
        final wl = options['wl'] as int;
        _stopAll();
        _schedule([
          for (var s = 0; s < _nst; s++)
            if (s ~/ 8 < mask.length && mask[s ~/ 8] & (1 << (s % 8)) != 0 && s + 1 != options['mas'])
              (s, (durs.length == 1 ? durs[0] : durs[s]) * wl ~/ 100),
        ], qi('pid') + 1);
        return _home;
      case '/cl':
        log.clear();
        return const SipResponse(303, '', location: '/vl');
      case '/sp':
        return _json({'result': (q['npw'] ?? '').isEmpty ? 3 : 1});
    }
    return const SipResponse(404, 'not found');
  }

  // ---------------------------------------------------------------- simulation

  /// Lays out runs one after another (SIP sequential mode) or all at once.
  void _schedule(List<(int, int)> items, int pid) {
    var t = _now;
    final seq = options['seq'] == 1;
    final delay = options['sdt'] as int;
    for (final (sid, secs) in items) {
      if (secs <= 0 || !_enabledStation(sid)) continue;
      _runs.add(_Run(sid, pid, t, t + secs));
      if (seq) t += secs + delay;
    }
  }

  bool _enabledStation(int sid) => ((stations['show'] as List)[sid ~/ 8] as int) & (1 << (sid % 8)) != 0;
  bool _ignoresRain(int sid) => ((stations['ir'] as List)[sid ~/ 8] as int) & (1 << (sid % 8)) != 0;

  /// Logs a run that is stopped (if it already started). Always returns true
  /// so it can be used inside removeWhere.
  bool _finish(_Run x, [int? end]) {
    final stop = end ?? _now;
    if (x.start < stop && options['lg'] == 1) {
      final start = x.start;
      log.add({
        'program': switch (x.pid) { 99 => 'Manual', 98 => 'Run-once', _ => _programName(x.pid) },
        'station': x.sid,
        'duration': _mmss(stop - start),
        'start': _hms(start % 86400),
        'date': _date(start ~/ 86400 * 86400),
      });
    }
    return true;
  }

  String _programName(int pid) {
    final i = pid - 1;
    final n = i >= 0 && i < programs.length ? '${programs[i]['name'] ?? ''}' : '';
    return n.isEmpty ? '$pid' : n;
  }

  void _stopAll() => _runs.removeWhere(_finish);

  /// Ends runs whose time is over.
  void _tick() {
    final now = _now;
    _runs.removeWhere((x) => x.end != null && x.end! <= now && _finish(x, x.end));
    if (rdst != 0 && rdst <= now) {
      rd = 0;
      rdst = 0;
    }
  }

  bool _isOn(int sid) {
    final now = _now;
    return _runs.any((x) => x.sid == sid && x.start <= now) ||
        (options['mas'] != 0 && sid + 1 == options['mas'] && _runs.any((x) => x.start <= now));
  }

  Map<String, dynamic> _settings() {
    final sbits = List.filled(_nbrd, 0);
    for (var s = 0; s < _nst; s++) {
      if (_isOn(s)) sbits[s ~/ 8] |= 1 << (s % 8);
    }
    return {
      'devt': _now, 'nbrd': _nbrd, 'en': en, 'rd': rd, 'rs': 0, 'mm': mm, 'rdst': rdst,
      'loc': options['loc'], 'sbits': sbits,
      'ps': [for (var s = 0; s < _nst; s++) _ps(s)],
      'lrun': [0, 0, 0, 0], 'ct': '42.0', 'tu': options['tu'],
    };
  }

  List<int> _ps(int sid) {
    final run = _runs.where((x) => x.sid == sid).firstOrNull;
    if (run == null) return [0, 0];
    final remaining = run.end == null ? 0 : run.end! - (run.start > _now ? run.start : _now);
    return [run.pid, remaining];
  }

  List<Map<String, dynamic>> _status() {
    final now = _now;
    final out = <Map<String, dynamic>>[
      {'systemName': options['name'], 'systemStatus': en, 'waterLevel': options['wl'], 'rainDelay': rd, 'mode': mm},
    ];
    for (var s = 0; s < _nst; s++) {
      if (!_enabledStation(s)) continue;
      final st = <String, dynamic>{
        'station': s, 'status': 'off', 'reason': '', 'master': 0, 'programName': '', 'remaining': 0,
        'name': _names[s],
      };
      if (en == 0) {
        st['reason'] = 'system_off';
      } else if (s + 1 == options['mas']) {
        st['master'] = 1;
        st['reason'] = 'master';
        if (_isOn(s)) st['status'] = 'on';
      } else {
        if (rd != 0 && !_ignoresRain(s)) st['reason'] = 'rain_delay';
        final run = _runs.where((x) => x.sid == s).firstOrNull;
        if (run != null) {
          st['status'] = run.start <= now ? 'on' : 'waiting';
          st['reason'] = 'program';
          st['programName'] = switch (run.pid) { 99 => 'Manual Mode', 98 => 'Run-once Program', _ => 'P${run.pid}' };
          st['remaining'] = _ps(s)[1];
        }
      }
      out.add(st);
    }
    return out;
  }

  /// A few journal entries so the demo shows the controller's notices.
  Map<String, dynamic> _events(int after, String log) {
    final now = _clock().toUtc().millisecondsSinceEpoch ~/ 1000;
    final evs = [
      {'id': 1, 'utc': now - 30 * 3600, 'type': 'power_outage', 'level': 'alert',
        'data': {'from': now - 34 * 3600, 'to': now - 30 * 3600}},
      {'id': 2, 'utc': now - 5 * 3600, 'type': 'rain_started', 'level': 'info', 'data': <String, dynamic>{}},
      {'id': 3, 'utc': now - 2 * 3600, 'type': 'rain_stopped', 'level': 'info', 'data': <String, dynamic>{}},
    ];
    final from = log == 'demo' ? after : 0;
    return {'log': 'demo', 'last_id': 3, 'events': [for (final e in evs) if ((e['id'] as int) > from) e]};
  }

  Map<String, dynamic> _config() => {
        'format': 'sip-config', 'version': 1, 'exported_at': _now, 'dse': _dse,
        'device': {'id': 'demo', 'name': options['name'], 'fwv': 'demo'},
        'options': Map.of(options),
        'stations': jsonDecode(jsonEncode(stations)),
        'programs': jsonDecode(jsonEncode(programs)),
      };

  /// Same validation rules as the bridge plugin (simplified).
  SipResponse _import(String body, {required bool dryRun}) {
    final Map<String, dynamic> doc;
    try {
      doc = jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return _bad(['invalid JSON']);
    }
    final errors = <String>[];
    final opts = (doc['options'] as Map?)?.cast<String, dynamic>() ?? {};
    for (final e in opts.entries) {
      if (!options.containsKey(e.key)) continue;
      if (options[e.key] is int && e.value is! int) errors.add('options.${e.key}: integer required');
      if (options[e.key] is String && e.value is! String) errors.add('options.${e.key}: string required');
    }
    for (final k in ['mton', 'mtoff']) {
      final v = opts[k];
      if (v is int && (v < -60 || v > 60)) errors.add('options.$k must be between -60 and 60');
    }
    final nbrd = opts['nbrd'] is int ? opts['nbrd'] as int : _nbrd;
    if (nbrd < 1 || nbrd > 64) errors.add('options.nbrd out of range');
    final st = (doc['stations'] as Map?)?.cast<String, dynamic>();
    if (st?['names'] != null && (st!['names'] as List).length != nbrd * 8) {
      errors.add('stations.names: ${nbrd * 8} names required');
    }
    for (final k in ['ir', 'iw', 'mo', 'show']) {
      if (st?[k] != null && (st![k] as List).length != nbrd) errors.add('stations.$k: $nbrd bytes required');
    }
    final progs = doc['programs'];
    if (progs != null) {
      for (final (i, p) in (progs as List).indexed) {
        if ((p['station_mask'] as List?)?.length != nbrd) errors.add('programs[$i].station_mask: $nbrd bytes required');
      }
    }
    if (errors.isNotEmpty) return _bad(errors);
    if (dryRun) return _json({'ok': true, 'dry_run': true});

    final applied = <String>[];
    if (opts.isNotEmpty) {
      if (nbrd != _nbrd) _resizeBoards(nbrd);
      for (final e in opts.entries) {
        if (options.containsKey(e.key) && e.key != 'nbrd') options[e.key] = e.value;
      }
      applied.add('options');
    }
    if (st != null) {
      for (final k in ['names', 'ir', 'iw', 'mo', 'show']) {
        if (st[k] != null) stations[k] = List.of(st[k] as List);
      }
      applied.add('stations');
    }
    if (progs != null) {
      programs = [for (final p in progs as List) Map<String, dynamic>.from(p as Map)];
      applied.add('programs');
    }
    return _json({'ok': true, 'applied': applied, 'config': _config()});
  }

  void _resizeBoards(int nbrd) {
    final names = _names;
    stations['names'] = [for (var s = 0; s < nbrd * 8; s++) s < names.length ? names[s] : 'S${(s + 1).toString().padLeft(2, '0')}'];
    for (final (k, fill) in [('ir', 0), ('iw', 0), ('mo', 0), ('show', 255)]) {
      final l = (stations[k] as List).cast<int>();
      stations[k] = [for (var b = 0; b < nbrd; b++) b < l.length ? l[b] : fill];
    }
    for (final p in programs) {
      final m = (p['station_mask'] as List).cast<int>();
      p['station_mask'] = [for (var b = 0; b < nbrd; b++) b < m.length ? m[b] : 0];
      final d = (p['duration_sec'] as List).cast<int>();
      if (d.length > 1) p['duration_sec'] = [for (var s = 0; s < nbrd * 8; s++) s < d.length ? d[s] : 0];
    }
    _runs.removeWhere((x) => x.sid >= nbrd * 8);
    options['nbrd'] = nbrd;
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
  static String _mmss(int secs) => '${_two(secs ~/ 60)}:${_two(secs % 60)}';
  static String _hms(int secs) => '${_two(secs ~/ 3600)}:${_two(secs % 3600 ~/ 60)}:${_two(secs % 60)}';
  static String _date(int epochDayStart) {
    final d = DateTime.fromMillisecondsSinceEpoch(epochDayStart * 1000, isUtc: true);
    return '${d.year}-${_two(d.month)}-${_two(d.day)}';
  }
}

class _Run {
  _Run(this.sid, this.pid, this.start, this.end);
  final int sid;

  /// 99 manual, 98 run once, otherwise program number (1-based).
  final int pid;
  final int start;

  /// null = until stopped.
  final int? end;
}
