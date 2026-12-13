import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/model/program.dart';

void main() {
  test('weekday and station bits follow SIP conventions', () {
    final p = Program.blank(nbrd: 2, individualDurations: false)..dayMask = 0;
    p.setWeekday(0, true); // Monday
    p.setWeekday(6, true); // Sunday
    expect(p.dayMask, 0x41);
    p.setStation(0, true);
    p.setStation(9, true);
    expect(p.stationMask, [1, 2]);
    expect(p.stationSelected(9), isTrue);
    p.setStation(0, false);
    expect(p.stationMask, [0, 2]);
  });

  test('interval programs convert between absolute and relative days', () {
    final p = Program.blank(nbrd: 1, individualDurations: false)
      ..type = 'interval'
      ..intervalDays = 3;
    const dse = 20000; // 20000 % 3 == 2
    p.setStartsIn(2, dse);
    expect(p.dayMask, (dse + 2) % 3);
    expect(p.startsInDays(dse), 2);
    expect(p.startsInDays(dse + 1), 1);
    expect(p.startsInDays(dse + 2), 0);
    // /cp expects the relative value and converts it back itself.
    expect(p.toChangeProgramJson(dse)['day_mask'], 2);
    expect(p.toJson()['day_mask'], p.dayMask);
  });

  test('durations and validation', () {
    final p = Program({
      'enabled': 1, 'type': 'alldays', 'day_mask': 0, 'interval_base_day': 0,
      'start_min': 600, 'stop_min': 500, 'cycle_min': 0,
      'duration_sec': [0], 'station_mask': [0], 'name': '', 'extra': 'kept',
    });
    expect(p.validate(nst: 8),
        containsAll(['endBeforeStart', 'noStations', 'noDays', 'noDuration']));
    p
      ..stopMin = 700
      ..durations = [90]
      ..setStation(1, true)
      ..setStation(2, true)
      ..setWeekday(2, true);
    expect(p.validate(nst: 8), isEmpty);
    expect(p.runMinutes(8), 3);
    expect(p.toJson()['extra'], 'kept');
    final ind = Program.blank(nbrd: 1, individualDurations: true);
    expect(ind.durations.length, 8);
  });

  test('copy is deep', () {
    final p = Program.blank(nbrd: 1, individualDurations: false);
    final c = p.copy()..setStation(3, true);
    expect(p.stationSelected(3), isFalse);
    expect(c.stationSelected(3), isTrue);
  });
}
