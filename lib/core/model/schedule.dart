import 'controller_models.dart';
import 'program.dart';

/// One watering of one station on the day being shown. Times are seconds since
/// that day's midnight: negative when it started the day before, above 86400
/// when it ends the day after.
class WateringSlot {
  const WateringSlot({
    required this.station,
    required this.start,
    required this.end,
    required this.planned,
    this.program,
    this.label = '',
  });

  /// A finished watering from SIP's log, seen on [day].
  factory WateringSlot.fromLog(LogEntry e, DateTime day, List<Program> programs) {
    final start = _clockSeconds(e.start) - (e.date == isoDate(day) ? 0 : 86400);
    // SIP logs the program's name, or its number when it has none.
    var index = programs.indexWhere((p) => p.name.isNotEmpty && p.name == e.program);
    if (index < 0) {
      final n = int.tryParse(e.program) ?? 0;
      if (n >= 1 && n <= programs.length) index = n - 1;
    }
    return WateringSlot(
      station: e.station,
      start: start,
      end: start + _clockSeconds(e.duration),
      planned: false,
      program: index < 0 ? null : index,
      label: e.program,
    );
  }

  final int station;
  final int start;
  final int end;

  /// Expected from the programs (true) or already done (false).
  final bool planned;

  /// Index in the program list; null for manual and run-once waterings and for
  /// programs that no longer exist.
  final int? program;

  /// Program as written in the log.
  final String label;

  int get seconds => end - start;

  /// "HH:MM:SS" → seconds, "MM:SS" (SIP durations, minutes may exceed 59) → seconds.
  static int _clockSeconds(String s) =>
      s.split(':').fold(0, (total, part) => total * 60 + (int.tryParse(part) ?? 0));
}

String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Works out what the programs will water on [day] (midnight, UTC), following
/// SIP's timing loop: with [sequential] stations, programs that come due while
/// another one is running are skipped, not queued.
///
/// [suppressed] tells whether a station would not water at that instant (rain
/// delay), in seconds since epoch on the controller clock.
List<WateringSlot> planDay({
  required DateTime day,
  required List<Program> programs,
  required int stations,
  bool sequential = true,
  int stationDelay = 0,
  int master = 0,
  int waterLevel = 100,
  bool Function(int sid)? ignoresWaterLevel,
  bool Function(int sid, int epochSeconds)? suppressed,
}) {
  final epoch = day.millisecondsSinceEpoch ~/ 1000;
  final out = <WateringSlot>[];
  final stationEnd = List.filled(stations, -86400);
  var freeAt = -86400;

  // Start the day before: its last run may cross midnight.
  for (final offset in const [-1, 0]) {
    final date = day.add(Duration(days: offset));
    final active = [
      for (final (i, p) in programs.indexed)
        if (p.runsOnDay(date) && p.durations.any((d) => d > 0)) (i, p),
    ];
    if (active.isEmpty) continue;
    for (var minute = 0; minute < 1440; minute++) {
      final minuteStart = offset * 86400 + minute * 60;
      if (sequential && minuteStart + 60 <= freeAt) continue; // busy
      final due = <int, (int, int)>{}; // station → (program, seconds)
      for (final (i, p) in active) {
        if (!p.startsAtMinute(minute)) continue;
        for (var sid = 0; sid < stations; sid++) {
          if (sid + 1 == master || !p.stationSelected(sid)) continue;
          final full = p.durationFor(sid);
          final scaled = ignoresWaterLevel?.call(sid) ?? false ? full : (full * waterLevel / 100).round();
          due[sid] = (i, scaled);
        }
      }
      if (due.isEmpty) continue;
      var t = sequential && freeAt > minuteStart ? freeAt : minuteStart;
      final now = t;
      for (var sid = 0; sid < stations; sid++) {
        final (program, seconds) = due[sid] ?? (0, 0);
        if (seconds <= 0 || (suppressed?.call(sid, epoch + now) ?? false)) continue;
        if (!sequential && stationEnd[sid] > now) continue; // already watering
        final start = sequential ? t : now;
        final end = start + seconds;
        out.add(WateringSlot(station: sid, start: start, end: end, planned: true, program: program));
        stationEnd[sid] = end;
        freeAt = end;
        t = end + stationDelay;
      }
    }
  }
  return [
    for (final s in out)
      if (s.end > 0 && s.start < 86400) s,
  ];
}
