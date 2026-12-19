import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/demo/demo_sip.dart';
import 'package:sip_mobile/core/model/controller_event.dart';
import 'package:sip_mobile/core/model/device_profile.dart';
import 'package:sip_mobile/core/transport/transport.dart';
import 'package:sip_mobile/state/controller_session.dart';
import 'package:sip_mobile/state/devices_model.dart';

import 'fake_sip.dart';
import 'session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

Map<String, dynamic> ev(int id, String type, {String level = 'info', Map<String, dynamic> data = const {}}) =>
    {'id': id, 'utc': 1800000000 + id * 60, 'type': type, 'level': level, 'data': data};

void main() {
  late MemoryDeviceStore store;
  late DevicesModel devices;
  late DeviceProfile profile;

  setUp(() {
    store = MemoryDeviceStore();
    devices = DevicesModel(store, MemoryConfigStore());
    profile = DeviceProfile(key: 'k', name: 'Farm');
  });

  ControllerSession session(SipTransport fake, {DeviceProfile? p}) => ControllerSession(
      profile: p ?? profile,
      kind: TransportKind.wifi,
      devices: devices,
      configs: MemoryConfigStore(),
      transportFactory: () => fake);

  test('shows new events once, newest first, and remembers them', () async {
    final fake = FakeSip()
      ..events = [
        ev(1, 'power_outage', level: 'alert', data: {'from': 1799990000, 'to': 1799999000}),
        ev(2, 'rain_started'),
      ];
    final s = session(fake);
    await s.connect();
    expect(s.newEvents.map((e) => e.type), ['rain_started', 'power_outage']);
    expect(s.newEvents.last.level, EventLevel.alert);
    expect(s.newEvents.last.dataTime('to'), DateTime.fromMillisecondsSinceEpoch(1799999000 * 1000, isUtc: true));
    await s.markEventsSeen();
    expect(s.newEvents, isEmpty);
    expect(store.saved.single.lastEventId, 2);
    s.dispose();

    fake.events!.add(ev(3, 'rain_stopped'));
    final again = session(fake);
    await again.connect();
    expect(again.newEvents.map((e) => e.id), [3]);
    again.dispose();
  });

  test('a reset journal is shown from the start', () async {
    profile
      ..eventsLog = 'OLD'
      ..lastEventId = 50;
    final fake = FakeSip()..events = [ev(1, 'clock_lost', level: 'alert')];
    final s = session(fake);
    await s.connect();
    expect(s.newEvents.single.type, 'clock_lost');
    s.dispose();
  });

  test('older bridges without a journal show nothing', () async {
    final s = session(FakeSip());
    await s.connect();
    expect(s.newEvents, isEmpty);
    s.dispose();
  });

  test('the demo has a few notices', () async {
    final s = session(DemoSip(latency: Duration.zero),
        p: DeviceProfile(key: ControllerSession.demoKey, name: 'Demo'));
    await s.connect();
    expect(s.newEvents.first.type, 'rain_stopped');
    expect(s.newEvents, hasLength(3));
    expect((await s.allEvents()), hasLength(3));
    s.dispose();
  });
}
