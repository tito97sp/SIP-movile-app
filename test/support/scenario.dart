// Shared end-to-end scenario: run against a live SIP (test/live) and against
// the demo simulator (test/demo_sip_test.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/api/sip_api.dart';
import 'package:sip_mobile/core/model/program.dart';
import 'package:sip_mobile/core/transport/transport.dart';

Future<void> scenario(SipTransport t, String label, {Duration settle = const Duration(seconds: 2)}) async {
  await t.connect();
  final api = SipApi(t);
  final info = await api.info();
  expect(info, isNotNull, reason: '$label: bridge info');

  final st = await api.settings();
  final nst = st.stations;

  // Manual control.
  await api.setManualMode(true);
  await api.setStation(0, true, seconds: 120);
  await Future<void>.delayed(settle);
  final on = await api.stationStatus();
  expect(on.first.state.name, anyOf('on', 'waiting'), reason: '$label: station 1 running');
  await api.setStation(0, false);
  await api.stopAll();
  await api.setManualMode(false);

  // Rain delay.
  await api.setRainDelay(3);
  expect((await api.settings()).rainDelayActive, isTrue);
  await api.setRainDelay(0);

  // Program create (interval) → read back → toggle → run → delete.
  final before = (await api.programs()).length;
  final p = Program.blank(nbrd: st.boards, individualDurations: false, name: '$label prog')
    ..type = 'interval'
    ..intervalDays = 3
    ..durations = [60]
    ..setStation(1, true);
  p.setStartsIn(2, st.daysSinceEpoch);
  p.stopMin = p.startMin + 1;
  await api.saveProgram(-1, p, daysSinceEpoch: st.daysSinceEpoch);
  var progs = await api.programs();
  expect(progs.length, before + 1);
  expect(progs.last.startsInDays(st.daysSinceEpoch), 2, reason: '$label: interval phase');
  await api.enableProgram(progs.length - 1, false);
  expect((await api.programs()).last.enabled, isFalse);
  await api.runProgram(progs.length - 1);
  await api.stopAll();
  await api.deleteProgram(progs.length - 1);
  expect((await api.programs()).length, before);

  // Run once.
  await api.runOnce(List.generate(nst, (i) => i == 2 ? 60 : 0));
  await api.stopAll();

  // Batch config: dry run, partial apply, invalid document.
  final cfg = await api.exportConfig();
  final names = List<String>.from(cfg.stations['names'] as List);
  names[0] = '$label zone';
  await api.importConfig({'stations': {'names': names}}, dryRun: true);
  final after = await api.importConfig({'options': {'wl': 90}, 'stations': {'names': names}});
  expect(after!.options['wl'], 90);
  expect((await api.stationInfo()).names.first, '$label zone');
  await expectLater(api.importConfig({'options': {'mton': 500}}), throwsA(isA<SipApiException>()));
  await api.importConfig({'options': {'wl': 100}});

  // Full round trip of the exported document.
  await api.importConfig(cfg.importDocument());

  // Log (may be empty).
  await api.log(st.deviceDateTime);
  await t.close();
}

