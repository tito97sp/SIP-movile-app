import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/api/sip_api.dart';
import 'package:sip_mobile/core/demo/demo_sip.dart';
import 'package:sip_mobile/core/model/controller_models.dart';

import 'support/scenario.dart';

void main() {
  test('demo simulator passes the same scenario as a real SIP', () async {
    await scenario(DemoSip(latency: Duration.zero), 'demo', settle: Duration.zero);
  });

  group('simulation on a controlled clock', () {
    late DateTime now;
    late DemoSip sip;
    late SipApi api;
    setUp(() {
      now = DateTime.utc(2026, 6, 1, 10);
      sip = DemoSip(clock: () => now, latency: Duration.zero);
      api = SipApi(sip);
    });

    Future<StationStatus> station(int sid) async =>
        (await api.stationStatus()).firstWhere((s) => s.sid == sid);

    test('manual run counts down and is logged when it ends', () async {
      await api.setManualMode(true);
      await api.setStation(1, true, seconds: 120);
      expect((await station(1)).state, StationState.on);
      now = now.add(const Duration(seconds: 50));
      expect((await station(1)).remainingSec, 70);
      expect((await api.settings()).stationOn(1), isTrue);
      now = now.add(const Duration(seconds: 80));
      expect((await station(1)).state, StationState.off);
      final log = await api.log(DateTime(2026, 6, 1));
      expect(log.where((e) => e.program == 'Manual' && e.station == 1 && e.duration == '02:00'), hasLength(1));
    });

    test('manual mode is required to start stations', () async {
      await expectLater(api.setStation(0, true), throwsA(isA<SipApiException>()));
    });

    test('run once runs stations in sequence', () async {
      await api.runOnce([60, 0, 120, 0, 0, 0, 0, 0]);
      expect((await station(0)).state, StationState.on);
      expect((await station(2)).state, StationState.waiting);
      now = now.add(const Duration(seconds: 61));
      expect((await station(0)).state, StationState.off);
      expect((await station(2)).state, StationState.on);
      now = now.add(const Duration(seconds: 200));
      expect((await api.stationStatus()).every((s) => s.state == StationState.off), isTrue);
    });

    test('program run applies the water level; stop all logs partial runs', () async {
      await api.importConfig({'options': {'wl': 50}});
      await api.runProgram(0); // stations 1-3, 900 s each at 100 %
      expect((await station(0)).remainingSec, 450);
      now = now.add(const Duration(seconds: 30));
      await api.stopAll();
      expect((await api.stationStatus()).every((s) => s.state == StationState.off), isTrue);
      final log = await api.log(DateTime(2026, 6, 1));
      expect(log.first.duration, '00:30');
      expect(log.first.program, 'Riego mañana');
    });

    test('rain delay expires on its own; disabled station is hidden', () async {
      await api.setRainDelay(2);
      expect((await api.settings()).rainDelayActive, isTrue);
      now = now.add(const Duration(hours: 2, seconds: 1));
      expect((await api.settings()).rainDelayActive, isFalse);
      expect((await api.stationStatus()).map((s) => s.sid), isNot(contains(7)));
    });

    test('changing the number of boards resizes stations and programs', () async {
      await api.importConfig({'options': {'nbrd': 2}});
      expect((await api.settings()).stations, 16);
      expect((await api.stationInfo()).names, hasLength(16));
      expect((await api.programs()).first.stationMask, hasLength(2));
    });
  });
}
