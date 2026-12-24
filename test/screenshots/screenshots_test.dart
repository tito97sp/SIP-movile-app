// Renders the main screens to PNG for documentation. Skipped unless
// SCREENSHOTS=1:   SCREENSHOTS=1 flutter test test/screenshots --update-goldens
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sip_mobile/app.dart';
import 'package:sip_mobile/core/model/device_profile.dart';
import 'package:sip_mobile/core/transport/transport.dart';
import 'package:sip_mobile/core/update/changelog.dart';
import 'package:sip_mobile/core/update/firmware_service.dart';
import 'package:sip_mobile/state/controller_session.dart';
import 'package:sip_mobile/state/firmware_model.dart';
import 'package:sip_mobile/state/devices_model.dart';
import 'package:sip_mobile/state/update_model.dart';
import 'package:sip_mobile/ui/screens/controller_screen.dart';

import '../fake_sip.dart';
import '../session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

Future<void> loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? '';
  final dir = '$sdk/bin/cache/artifacts/material_fonts';
  Future<ByteData> f(String n) async => ByteData.sublistView(await File('$dir/$n').readAsBytes());
  await (FontLoader('Roboto')
        ..addFont(f('Roboto-Regular.ttf'))
        ..addFont(f('Roboto-Medium.ttf'))
        ..addFont(f('Roboto-Bold.ttf')))
      .load();
  // App font (pubspec asset); flutter test does not load bundled fonts by itself.
  final manrope = await File('assets/fonts/Manrope-Variable.ttf').readAsBytes();
  await (FontLoader('Manrope')..addFont(Future.value(ByteData.sublistView(manrope)))).load();
  await (FontLoader('MaterialIcons')..addFont(f('MaterialIcons-Regular.otf'))).load();
}

void main() {
  final enabled = Platform.environment['SCREENSHOTS'] == '1';

  late DevicesModel devices;
  late FakeSip fake;
  late DeviceProfile farm;

  setUp(() async {
    devices = DevicesModel(MemoryDeviceStore(), MemoryConfigStore());
    farm = DeviceProfile(
        key: 'a', name: 'Finca Norte', bleName: 'SIP-a1b2c3', pin: '123456', ssid: 'SIP-a1b2c3',
        lastTransport: TransportKind.wifi);
    await devices.upsert(farm);
    await devices.upsert(DeviceProfile(key: 'b', name: 'Olivar Sur', bleName: 'SIP-77f0e1', pin: '1', ip: ''));
    await devices.load();
    fake = FakeSip()
      ..mm = 1
      ..names = ['Goteo olivos', 'Huerta', 'Frutales', 'Césped', 'Invernadero', 'Setos', 'Viña', 'Reserva']
      ..statusOverride = {
        1: {'status': 'on', 'reason': 'program', 'programName': 'Manual Mode', 'remaining': 754},
        2: {'status': 'waiting', 'reason': 'program', 'programName': 'P1', 'remaining': 900},
      }
      ..pd = [
        {'name': 'Riego mañana', 'enabled': 1, 'type': 'alldays', 'day_mask': 0x55, 'interval_base_day': 0,
         'start_min': 390, 'stop_min': 420, 'cycle_min': 0, 'duration_sec': [900], 'station_mask': [7]},
        {'name': 'Invernadero', 'enabled': 1, 'type': 'interval', 'day_mask': 1, 'interval_base_day': 2,
         'start_min': 480, 'stop_min': 1200, 'cycle_min': 180, 'duration_sec': [300], 'station_mask': [16]},
        {'name': 'Césped verano', 'enabled': 0, 'type': 'evendays', 'day_mask': 127, 'interval_base_day': 0,
         'start_min': 1290, 'stop_min': 1320, 'cycle_min': 0, 'duration_sec': [1200], 'station_mask': [8]},
      ];
  });

  Future<void> pumpApp(WidgetTester tester, Widget home,
      {FirmwarePackage? package, Changelog piChangelog = Changelog.empty, UpdateModel? updates}) async {
    await tester.runAsync(loadFonts);
    debugDisableShadows = false; // soft shadows as on a phone
    addTearDown(() => debugDisableShadows = true);
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.625;
    tester.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: devices),
      ChangeNotifierProvider(create: (_) => updates ?? UpdateModel(supported: false)),
      ChangeNotifierProvider(
          create: (_) => FirmwareModel()
            ..package = package
            ..changelog = piChangelog
            ..stage = package == null ? FirmwareStage.idle : FirmwareStage.ready),
    ], child: const SipApp()));
    await tester.pump(const Duration(seconds: 1));
    if (home is! SipApp) {
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(MaterialPageRoute<void>(builder: (_) => home));
    }
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../../docs/screenshots/$name.png'));
  }

  ControllerScreen controller() =>
      ControllerScreen(profile: farm, kind: TransportKind.wifi, transportFactory: () => fake);

  testWidgets('controllers list', (t) async {
    await pumpApp(t, const SipApp());
    await shot(t, '1_controllers');
  }, skip: !enabled);

  testWidgets('status', (t) async {
    await pumpApp(t, controller());
    await shot(t, '2_status');
  }, skip: !enabled);

  testWidgets('programs', (t) async {
    await pumpApp(t, controller());
    await t.tap(find.text('Programas').last);
    await t.pump(const Duration(seconds: 1));
    await shot(t, '3_programs');
    await t.tap(find.text('Editar').first);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await shot(t, '4_program_editor');
  }, skip: !enabled);

  testWidgets('watering calendar', (t) async {
    // The fake controller's clock reads 06:00 on Friday, 4 October 2024.
    fake
      ..mm = 0
      ..statusOverride = {}
      ..log = [
        {'program': 'Manual', 'station': 3, 'duration': '40:00', 'start': '01:10:00', 'date': '2024-10-04'},
        {'program': 'Césped verano', 'station': 5, 'duration': '55:00', 'start': '03:30:00', 'date': '2024-10-04'},
      ]
      ..pd[0]['duration_sec'] = [2700]
      ..pd[1]['day_mask'] = 0;
    await pumpApp(t, controller());
    await t.tap(find.text('Programas').last);
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Calendario'));
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(seconds: 1));
    await shot(t, '12_calendar');
    await t.tap(find.text('Invernadero').first);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await shot(t, '13_calendar_station');
  }, skip: !enabled);

  testWidgets('settings', (t) async {
    await pumpApp(t, controller());
    await t.tap(find.text('Ajustes').last);
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(seconds: 1));
    await shot(t, '5_settings');
  }, skip: !enabled);

  testWidgets('controller notices', (t) async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    fake
      ..statusOverride = {}
      ..events = [
        {'id': 1, 'utc': now - 30 * 3600, 'type': 'power_outage', 'level': 'alert',
          'data': {'from': now - 34 * 3600, 'to': now - 30 * 3600 - 1500}},
        {'id': 2, 'utc': now - 5 * 3600, 'type': 'rain_started', 'level': 'info', 'data': <String, dynamic>{}},
        {'id': 3, 'utc': now - 2 * 3600, 'type': 'rain_stopped', 'level': 'info', 'data': <String, dynamic>{}},
      ];
    await pumpApp(t, controller());
    await shot(t, '7_controller_notices');
  }, skip: !enabled);

  testWidgets('controller update offered', (t) async {
    fake
      ..updateApi = true
      ..fwv = '4.1.60'
      ..statusOverride = {};
    await pumpApp(t, controller(),
        package: const FirmwarePackage(version: '4.1.62', sha256: '', size: 1, path: '/tmp/x'));
    await shot(t, '6_controller_update');
  }, skip: !enabled);

  testWidgets('controller update in the background', (t) async {
    final file = File('${Directory.systemTemp.createTempSync('shot').path}/sip.tar.gz')
      ..writeAsBytesSync(List.filled(480 * 1024, 7));
    addTearDown(() => file.parent.deleteSync(recursive: true));
    final hold = Completer<void>();
    fake
      ..updateApi = true
      ..fwv = '4.1.60'
      ..fwvAfterApply = '4.1.62'
      ..before = (r) async {
        if (r.path == '/api/v1/update/chunk' && r.query['offset'] != '0') await hold.future;
      };
    await pumpApp(t, controller(),
        package: FirmwarePackage(version: '4.1.62', sha256: 'x', size: 480 * 1024, path: file.path));
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    await t.tap(find.text('Actualizar'));
    await settle();
    await t.tap(find.text('Actualizar').last);
    await settle();
    await shot(t, '10_controller_updating');
    await t.tap(find.byType(BackButton));
    await settle();
    await shot(t, '11_background_update');
    ControllerSession.restartGrace = Duration.zero;
    hold.complete();
    await settle();
  }, skip: !enabled);

  Map<String, dynamic> rel(String v, String date, List<(String, String)> changes) => {
        'version': v,
        'date': date,
        'changes': [for (final (t, text) in changes) {'type': t, 'text': text}],
      };

  testWidgets('what is new in the app', (t) async {
    final updates = UpdateModel(supported: false)
      ..currentVersion = '0.5.0'
      ..whatsNew = Changelog.fromJson({
        'releases': [
          rel('0.5.0', '2026-12-19', [
            ('feat', 'cambios de cada versión de la app y del controlador'),
            ('feat', 'instalar la app en iPhone con SideStore'),
            ('fix', 'la hora del controlador se corrige también por Bluetooth'),
          ]),
        ],
      });
    await pumpApp(t, const SipApp(), updates: updates);
    await t.pump(const Duration(seconds: 1));
    await shot(t, '8_whats_new');
  }, skip: !enabled);

  testWidgets('controller update changes', (t) async {
    fake
      ..updateApi = true
      ..fwv = '4.1.62'
      ..statusOverride = {};
    await pumpApp(t, controller(),
        package: const FirmwarePackage(version: '4.2.1', sha256: '', size: 1, path: '/tmp/x'),
        piChangelog: Changelog.fromJson({
          'releases': [
            rel('4.2.1', '2026-12-22', [('fix', 'el sensor de lluvia ya no pausa los programas manuales')]),
            rel('4.2.0', '2026-12-19', [
              ('feat', 'el controlador cuenta qué cambia en cada versión'),
              ('feat', 'diario de avisos para el móvil'),
              ('perf', 'arranque más rápido en Raspberry Pi Zero'),
            ]),
          ],
        }));
    await t.tap(find.text('Ver cambios'));
    await t.pump(const Duration(seconds: 1));
    await shot(t, '9_controller_changes');
  }, skip: !enabled);
}
