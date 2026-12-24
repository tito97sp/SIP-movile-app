import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/model/controller_models.dart';
import 'package:sip_mobile/core/model/device_profile.dart';
import 'package:sip_mobile/core/storage/config_store.dart';
import 'package:sip_mobile/core/storage/device_store.dart';
import 'package:sip_mobile/core/transport/transport.dart';
import 'package:sip_mobile/state/controller_session.dart';
import 'package:sip_mobile/state/devices_model.dart';

import 'fake_sip.dart';

class MemoryDeviceStore extends DeviceStore {
  List<DeviceProfile> saved = [];
  @override
  Future<List<DeviceProfile>> load() async => saved;
  @override
  Future<void> saveAll(List<DeviceProfile> devices) async => saved = List.of(devices);
  @override
  Future<void> deleteSecrets(String key) async {}
}

class MemoryConfigStore extends ConfigStore {
  final cache = <String, ConfigSnapshot>{};
  @override
  Future<void> save(String deviceKey, ConfigSnapshot cfg) async => cache[deviceKey] = cfg;
  @override
  Future<ConfigSnapshot?> load(String deviceKey) async => cache[deviceKey];
}

void main() {
  late MemoryDeviceStore store;
  late MemoryConfigStore configs;
  late DevicesModel devices;

  setUp(() {
    store = MemoryDeviceStore();
    configs = MemoryConfigStore();
    devices = DevicesModel(store, configs);
  });

  ControllerSession session(FakeSip fake, DeviceProfile p) => ControllerSession(
      profile: p, kind: TransportKind.wifi, devices: devices, configs: configs, transportFactory: () => fake);

  test('simultaneous reconnections share one attempt', () async {
    var opened = 0;
    final s = ControllerSession(
        profile: DeviceProfile(key: 'k1', name: 'Farm'),
        kind: TransportKind.wifi,
        devices: devices,
        configs: configs,
        transportFactory: () {
          opened++;
          return FakeSip();
        });
    await Future.wait([s.connect(), s.connect()]);
    expect(opened, 1);
    expect(s.state, SessionState.connected);
    await s.connect();
    expect(opened, 2);
    s.dispose();
  });

  test('connect loads everything, caches config and remembers the link', () async {
    final p = DeviceProfile(key: 'k1', name: 'Farm');
    final s = session(FakeSip(), p);
    await s.connect();
    expect(s.state, SessionState.connected);
    expect(s.stations.length, 8);
    expect(s.config!.deviceId, 'abc123');
    expect(configs.cache['k1'], isNotNull);
    expect(store.saved.single.lastTransport, TransportKind.wifi);
    expect(store.saved.single.deviceId, 'abc123');
    s.dispose();
  });

  test('demo sessions are never saved', () async {
    final s = ControllerSession(
        profile: DeviceProfile(key: ControllerSession.demoKey, name: 'Demo'),
        kind: TransportKind.wifi, devices: devices, configs: configs, transportFactory: FakeSip.new);
    await s.connect();
    expect(s.state, SessionState.connected);
    expect(store.saved, isEmpty);
    expect(configs.cache, isEmpty);
    s.dispose();
  });

  test('missing passphrase asks the user, then reconnects', () async {
    final p = DeviceProfile(key: 'k2', name: 'Farm');
    final s = session(FakeSip(passphrase: 'opendoor'), p);
    await s.connect();
    expect(s.state, SessionState.failed);
    expect(s.needsPassphrase, isTrue);
    await s.setPassphrase('opendoor');
    expect(s.state, SessionState.connected);
    expect(store.saved.single.passphrase, 'opendoor');
    s.dispose();
  });

  test('actions refresh state; dropped link is reported', () async {
    final fake = FakeSip();
    final s = session(fake, DeviceProfile(key: 'k3', name: 'Farm'));
    await s.connect();
    await s.run((api) => api.setSystemEnabled(false));
    expect(s.settings!.enabled, isFalse);
    fake.dropLink();
    await Future<void>.delayed(Duration.zero);
    expect(s.state, SessionState.disconnected);
    s.dispose();
  });

  test('a controller that stops answering is reconnected', () async {
    ControllerSession.pollEvery = const Duration(milliseconds: 20);
    addTearDown(() => ControllerSession.pollEvery = null);
    final fake = FakeSip();
    final s = session(fake, DeviceProfile(key: 'k4', name: 'Farm'));
    await s.connect();
    expect(fake.connects, 1);
    fake
      ..stale = true
      ..en = 0;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(fake.connects, 2);
    expect(s.state, SessionState.connected);
    expect(s.settings!.enabled, isFalse);
    s.dispose();
  });
}
