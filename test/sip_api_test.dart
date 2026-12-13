import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/api/sip_api.dart';
import 'package:sip_mobile/core/model/program.dart';

import 'fake_sip.dart';

void main() {
  test('reads controller state', () async {
    final api = SipApi(FakeSip());
    final st = await api.settings();
    expect(st.daysSinceEpoch, 20000);
    expect(st.stations, 8);
    expect((await api.stationStatus()).length, 8);
    expect((await api.stationInfo()).nameOf(2), 'Zone 3');
    expect((await api.info())!.id, 'abc123');
    final log = await api.log(DateTime(2024, 3, 5));
    expect(log.single.date, '2024-03-05');
  });

  test('passphrase is sent and auth failures are detected', () async {
    final fake = FakeSip(passphrase: 'opendoor');
    expect(() => SipApi(fake).settings(), throwsA(isA<SipAuthException>()));
    expect(() => SipApi(fake, passphrase: 'bad').settings(), throwsA(isA<SipAuthException>()));
    await SipApi(fake, passphrase: 'opendoor').settings();
    expect(fake.requests.last.query['pw'], 'opendoor');
  });

  test('write actions: redirect = success, text = error', () async {
    final fake = FakeSip();
    final api = SipApi(fake);
    await api.setRainDelay(24);
    expect(fake.rd, 24);
    await expectLater(api.setStation(0, true, seconds: 60),
        throwsA(isA<SipApiException>().having((e) => e.message, 'message', 'Manual mode not active.')));
    await api.setManualMode(true);
    await api.setStation(0, true, seconds: 60);
    expect(fake.requests.last.query, {'sid': '1', 'set_to': '1', 'set_time': '60'});
  });

  test('program save round trip keeps interval phase', () async {
    final fake = FakeSip();
    final api = SipApi(fake);
    final p = Program.blank(nbrd: 1, individualDurations: false)
      ..type = 'interval'
      ..intervalDays = 3
      ..setStation(0, true);
    p.setStartsIn(1, 20000);
    await api.saveProgram(-1, p, daysSinceEpoch: 20000);
    final back = (await api.programs()).single;
    expect(back.dayMask, p.dayMask);
    expect(back.startsInDays(20000), 1);
  });

  test('config import reports validation errors', () async {
    final api = SipApi(FakeSip());
    await expectLater(
        api.importConfig({'options': {'wl': 'x'}}),
        throwsA(isA<SipApiException>().having((e) => e.message, 'm', contains('options.wl'))));
    final cfg = await api.importConfig({'options': {'wl': 80}});
    expect(cfg!.options['wl'], 80);
  });

  test('missing bridge is reported as null info', () async {
    expect(await SipApi(FakeSip(bridge: false)).info(), isNull);
  });
}
