import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/model/controller_models.dart';
import 'package:sip_mobile/core/model/program.dart';
import 'package:sip_mobile/core/model/schedule.dart';

Program prog(int start, List<int> stations, int seconds,
        {int? stop, int cycle = 0, String type = 'alldays', int mask = 127, int interval = 0, String name = ''}) =>
    Program({
      'enabled': 1, 'type': type, 'day_mask': mask, 'interval_base_day': interval,
      'start_min': start, 'stop_min': stop ?? start + 1, 'cycle_min': cycle,
      'duration_sec': [seconds], 'station_mask': [stations.fold(0, (m, s) => m | 1 << s)], 'name': name,
    });

void main() {
  final tuesday = DateTime.utc(2027, 1, 5);
  List<(int, int, int)> plan(List<Program> p, {DateTime? day, bool seq = true, int delay = 0, int master = 0,
          int wl = 100, bool Function(int)? fullWater, bool Function(int, int)? suppressed}) =>
      [
        for (final s in planDay(day: day ?? tuesday, programs: p, stations: 8, sequential: seq, stationDelay: delay,
            master: master, waterLevel: wl, ignoresWaterLevel: fullWater, suppressed: suppressed))
          (s.station, s.start ~/ 60, s.end ~/ 60),
      ];

  test('stations water one after another, with the station delay', () {
    expect(plan([prog(360, [0, 1, 2], 600)], delay: 60), [(0, 360, 370), (1, 371, 381), (2, 382, 392)]);
  });

  test('concurrent stations start together', () {
    expect(plan([prog(360, [0, 1], 600)], seq: false), [(0, 360, 370), (1, 360, 370)]);
  });

  test('a program due while another one waters is skipped when sequential', () {
    final a = prog(360, [0], 1800), b = prog(370, [1], 600), c = prog(390, [2], 600);
    expect(plan([a, b, c]), [(0, 360, 390), (2, 390, 400)]);
    expect(plan([a, b], seq: false), [(0, 360, 390), (1, 370, 380)]);
  });

  test('a program due in the minute another one ends starts right after', () {
    final s = planDay(day: tuesday, stations: 8, programs: [prog(360, [0], 620), prog(370, [1], 60)]);
    expect([for (final x in s) (x.start, x.end)], [(21600, 22220), (22220, 22280)]);
  });

  test('repeats until the end time, end excluded', () {
    expect(plan([prog(480, [4], 300, stop: 840, cycle: 180)]).map((e) => e.$2), [480, 660]);
  });

  test('master is not scheduled; water level scales unless ignored', () {
    expect(plan([prog(360, [0, 1, 2], 600)], master: 1, wl: 50, fullWater: (s) => s == 2),
        [(1, 360, 365), (2, 365, 375)]);
  });

  test('rain delay leaves out only what it covers', () {
    final until = tuesday.millisecondsSinceEpoch ~/ 1000 + 7 * 3600;
    expect(plan([prog(360, [0, 1], 600), prog(480, [0], 600)], suppressed: (s, at) => s != 1 && at < until),
        [(1, 360, 370), (0, 480, 490)]);
  });

  test('a run that crosses midnight shows on both days', () {
    final p = [prog(1430, [0], 1800, mask: 1)]; // Mondays 23:50
    expect(plan(p, day: DateTime.utc(2027, 1, 4)), [(0, 1430, 1460)]);
    expect(plan(p), [(0, -10, 20)]);
  });

  test('days follow SIP rules', () {
    bool on(Program p, int y, int m, int d) => p.runsOnDay(DateTime.utc(y, m, d));
    expect(on(prog(0, [0], 60, mask: 2), 2027, 1, 5), isTrue); // Tuesday
    expect(on(prog(0, [0], 60, mask: 1), 2027, 1, 5), isFalse);
    final odd = prog(0, [0], 60, type: 'odddays'), even = prog(0, [0], 60, type: 'evendays');
    expect(on(odd, 2027, 1, 5), isTrue);
    expect(on(odd, 2027, 1, 31), isFalse);
    expect(on(odd, 2028, 2, 29), isFalse);
    expect(on(even, 2027, 1, 6), isTrue);
    final dse = tuesday.millisecondsSinceEpoch ~/ 86400000;
    final every3 = prog(0, [0], 60, type: 'interval', interval: 3)..setStartsIn(1, dse);
    expect([for (var d = 5; d < 10; d++) on(every3, 2027, 1, d)], [false, true, false, false, true]);
    expect(on(prog(0, [0], 60)..enabled = false, 2027, 1, 5), isFalse);
  });

  test('log records keep their program and may start the day before', () {
    final programs = [prog(0, [0], 60, name: 'Huerta'), prog(0, [0], 60)];
    WateringSlot slot(String program, String date) => WateringSlot.fromLog(
        LogEntry({'program': program, 'station': 2, 'duration': '90:30', 'start': '23:00:00', 'date': date}),
        tuesday, programs);
    final a = slot('Huerta', '2027-01-05');
    expect((a.program, a.start, a.seconds, a.planned), (0, 23 * 3600, 90 * 60 + 30, false));
    expect(slot('2', '2027-01-04').start, -3600);
    expect(slot('2', '2027-01-04').program, 1);
    expect(slot('Manual', '2027-01-05').program, isNull);
  });
}
