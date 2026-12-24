/// A SIP program as stored in SIP's `programData.json` (served by `/jp`).
///
/// Fields mirror SIP exactly so that a program can be round-tripped
/// (including unknown keys) and used in offline configuration files.
class Program {
  Program(Map<String, dynamic> json) : _raw = Map<String, dynamic>.from(json);

  /// New program with defaults for a controller with [nbrd] boards.
  factory Program.blank({required int nbrd, required bool individualDurations, String name = ''}) =>
      Program({
        'enabled': 1,
        'type': 'alldays',
        'day_mask': 127,
        'interval_base_day': 0,
        'start_min': 6 * 60,
        'stop_min': 6 * 60 + 1,
        'cycle_min': 0,
        'duration_sec': individualDurations ? List.filled(nbrd * 8, 0) : [600],
        'station_mask': List.filled(nbrd, 0),
        'name': name,
      });

  final Map<String, dynamic> _raw;

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(_raw);
  Program copy() => Program(_deepCopy(_raw) as Map<String, dynamic>);

  static Object? _deepCopy(Object? v) => switch (v) {
        Map m => {for (final e in m.entries) e.key as String: _deepCopy(e.value)},
        List l => [for (final x in l) _deepCopy(x)],
        _ => v,
      };

  String get name => _raw['name'] as String? ?? '';
  set name(String v) => _raw['name'] = v;

  bool get enabled => (_raw['enabled'] as num? ?? 0) != 0;
  set enabled(bool v) => _raw['enabled'] = v ? 1 : 0;

  /// alldays | evendays | odddays | interval
  String get type => _raw['type'] as String? ?? 'alldays';
  set type(String v) => _raw['type'] = v;

  int get dayMask => (_raw['day_mask'] as num? ?? 0).toInt();
  set dayMask(int v) => _raw['day_mask'] = v;

  int get intervalDays => (_raw['interval_base_day'] as num? ?? 0).toInt();
  set intervalDays(int v) => _raw['interval_base_day'] = v;

  int get startMin => (_raw['start_min'] as num? ?? 0).toInt();
  set startMin(int v) => _raw['start_min'] = v;

  int get stopMin => (_raw['stop_min'] as num? ?? 0).toInt();
  set stopMin(int v) => _raw['stop_min'] = v;

  /// 0 = runs once at [startMin]; otherwise repeats every N minutes until [stopMin].
  int get cycleMin => (_raw['cycle_min'] as num? ?? 0).toInt();
  set cycleMin(int v) => _raw['cycle_min'] = v;

  List<int> get durations =>
      [for (final d in (_raw['duration_sec'] as List? ?? const [])) (d as num).toInt()];
  set durations(List<int> v) => _raw['duration_sec'] = List<int>.from(v);

  List<int> get stationMask =>
      [for (final d in (_raw['station_mask'] as List? ?? const [])) (d as num).toInt()];
  set stationMask(List<int> v) => _raw['station_mask'] = List<int>.from(v);

  bool get isInterval => type == 'interval';

  /// Weekday selection, index 0 = Monday ... 6 = Sunday (SIP convention).
  bool weekday(int i) => dayMask & (1 << i) != 0;
  void setWeekday(int i, bool on) =>
      dayMask = on ? (dayMask | (1 << i)) : (dayMask & ~(1 << i));

  /// Whether SIP considers this program on [date] (same rules as its `prog_match`).
  bool runsOnDay(DateTime date) {
    if (!enabled) return false;
    if (isInterval) {
      final days = DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/ 86400000;
      return intervalDays > 0 && days % intervalDays == dayMask;
    }
    if (!weekday(date.weekday - 1)) return false;
    return switch (type) {
      'evendays' => date.day.isEven,
      'odddays' => date.day.isOdd && date.day != 31 && !(date.month == 2 && date.day == 29),
      _ => true,
    };
  }

  /// Whether a run is due at [minute] of a day it runs on.
  bool startsAtMinute(int minute) {
    if (minute < startMin || minute >= stopMin) return false;
    return cycleMin == 0 ? minute == startMin : (minute - startMin) % cycleMin == 0;
  }

  bool stationSelected(int sid) {
    final m = stationMask;
    final b = sid ~/ 8;
    return b < m.length && m[b] & (1 << (sid % 8)) != 0;
  }

  void setStation(int sid, bool on) {
    final m = stationMask;
    final b = sid ~/ 8;
    while (m.length <= b) {
      m.add(0);
    }
    m[b] = on ? (m[b] | (1 << (sid % 8))) : (m[b] & ~(1 << (sid % 8)));
    stationMask = m;
  }

  /// Duration of station [sid] in seconds (handles single/individual modes).
  int durationFor(int sid) {
    final d = durations;
    if (d.isEmpty) return 0;
    return d.length == 1 ? d[0] : (sid < d.length ? d[sid] : 0);
  }

  // ---- interval programs --------------------------------------------------
  // SIP stores `day_mask` = (days since epoch + starting-in) % interval, i.e. an
  // absolute phase; its editor (/cp) expects the relative "starts in N days".

  /// Days until the next run, given the controller's days-since-epoch [dse].
  int startsInDays(int dse) =>
      intervalDays <= 0 ? 0 : ((dayMask - dse) % intervalDays + intervalDays) % intervalDays;

  /// Sets the absolute phase from a relative "starts in [days]" value.
  void setStartsIn(int days, int dse) {
    if (intervalDays > 0) dayMask = (dse + days) % intervalDays;
  }

  /// Copy suitable for SIP's `/cp` endpoint, which converts relative → absolute.
  Map<String, dynamic> toChangeProgramJson(int dse) {
    final j = toJson();
    if (isInterval) j['day_mask'] = startsInDays(dse);
    return j;
  }

  /// Total minutes one run takes (sum of selected stations, sequential).
  int runMinutes(int nst) {
    var secs = 0;
    for (var s = 0; s < nst; s++) {
      if (stationSelected(s)) secs += durationFor(s);
    }
    return (secs + 59) ~/ 60;
  }

  /// Validation errors (keys for localisation); empty when valid.
  List<String> validate({required int nst}) {
    final errs = <String>[];
    if (startMin >= stopMin) errs.add('endBeforeStart');
    if (!List.generate(nst, stationSelected).contains(true)) errs.add('noStations');
    if (isInterval && intervalDays < 1) errs.add('badInterval');
    if (!isInterval && dayMask & 0x7F == 0) errs.add('noDays');
    if (durations.every((d) => d == 0)) errs.add('noDuration');
    return errs;
  }
}
