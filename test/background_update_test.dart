import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sip_mobile/app.dart';
import 'package:sip_mobile/core/model/device_profile.dart';
import 'package:sip_mobile/core/transport/transport.dart';
import 'package:sip_mobile/core/update/firmware_service.dart';
import 'package:sip_mobile/state/controller_session.dart';
import 'package:sip_mobile/state/devices_model.dart';
import 'package:sip_mobile/state/firmware_model.dart';
import 'package:sip_mobile/state/update_model.dart';
import 'package:sip_mobile/ui/screens/controller_screen.dart';

import 'fake_sip.dart';
import 'session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

void main() {
  late Directory tmp;
  late DevicesModel devices;
  late DeviceProfile farm;
  late FakeSip fake;
  late Completer<void> chunk, apply;
  late FirmwarePackage package;

  setUp(() async {
    ControllerSession.restartGrace = Duration.zero;
    tmp = Directory.systemTemp.createTempSync('bg');
    final bytes = List<int>.generate(1000, (i) => i % 251);
    final file = File('${tmp.path}/sip.tar.gz')..writeAsBytesSync(bytes);
    package = FirmwarePackage(
        version: '4.1.62', sha256: '${sha256.convert(bytes)}', size: bytes.length, path: file.path);
    devices = DevicesModel(MemoryDeviceStore(), MemoryConfigStore());
    farm = DeviceProfile(key: 'a', name: 'Farm A', ssid: 'SIP-a', bleName: 'SIP-a', pin: '1');
    await devices.upsert(farm);
    await devices.upsert(DeviceProfile(key: 'b', name: 'Farm B', ssid: 'SIP-b', bleName: 'SIP-b', pin: '1'));
    await devices.load();
    chunk = Completer<void>();
    apply = Completer<void>();
    fake = FakeSip()
      ..updateApi = true
      ..fwv = '4.1.60'
      ..fwvAfterApply = '4.1.62'
      ..before = (r) async {
        if (r.path == '/api/v1/update/chunk') await chunk.future;
        if (r.path == '/api/v1/update/apply') await apply.future;
      };
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  /// Lets timers, transitions and real file reads advance.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> startUpdate(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 2280);
    t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);
    await t.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: devices),
      ChangeNotifierProvider(create: (_) => UpdateModel(supported: false)),
      ChangeNotifierProvider(create: (_) => FirmwareModel()..package = package),
    ], child: const SipApp()));
    t.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(
        builder: (_) => ControllerScreen(profile: farm, kind: TransportKind.wifi, transportFactory: () => fake)));
    await settle(t);
    await t.tap(find.text('Update'));
    await settle(t);
    await t.tap(find.text('Update').last);
    await settle(t);
    expect(find.textContaining('Sending to the controller'), findsOneWidget);
  }

  testWidgets('the tabs stay usable while it uploads and restarts', (t) async {
    await startUpdate(t);
    await t.tap(find.text('Programs').last);
    await settle(t);
    expect(find.textContaining('Sending to the controller'), findsOneWidget);
    chunk.complete();
    await settle(t);
    expect(find.text('Installing…'), findsOneWidget);
    expect(find.text('Programs'), findsWidgets);
    apply.complete();
    await settle(t);
    await t.tap(find.text('Status').last);
    await settle(t);
    expect(find.text('Controller updated to version 4.1.62'), findsOneWidget);
    await t.pageBack();
    await settle(t);
    expect(fake.connected, isFalse);
  });

  testWidgets('goes on after leaving the controller and tells how it went', (t) async {
    await startUpdate(t);
    await t.pageBack();
    await settle(t);
    expect(find.text('Farm A'), findsOneWidget);
    expect(find.textContaining('Sending to the controller'), findsOneWidget);

    // The phone can only be on one hotspot.
    await t.tap(find.text('SIP-b').first);
    await settle(t);
    expect(find.textContaining('Farm A is being updated over Wi-Fi'), findsOneWidget);

    chunk.complete();
    apply.complete();
    await settle(t);
    expect(find.text('Controller updated to version 4.1.62'), findsOneWidget);
    expect(fake.applied, 1);
    expect(fake.connected, isFalse);
    await t.tap(find.byIcon(Icons.close_rounded));
    await settle(t);
    expect(find.text('Controller updated to version 4.1.62'), findsNothing);
    await t.pump(const Duration(seconds: 5)); // toast
  });

  testWidgets('opening the controller again returns to the running update', (t) async {
    await startUpdate(t);
    await t.pageBack();
    await settle(t);
    await t.tap(find.text('SIP-a').first);
    await settle(t);
    expect(find.textContaining('Sending to the controller'), findsOneWidget);
    expect(find.text('Programs'), findsOneWidget);
    chunk.complete();
    apply.complete();
    await settle(t);
    expect(find.text('Controller updated to version 4.1.62'), findsOneWidget);
    expect(fake.requests.where((r) => r.path == '/api/v1/update/begin').length, 1);
    await t.pageBack();
    await settle(t);
  });
}
