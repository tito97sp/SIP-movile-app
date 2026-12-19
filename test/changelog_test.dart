import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sip_mobile/core/model/device_profile.dart';
import 'package:sip_mobile/core/transport/transport.dart';
import 'package:sip_mobile/core/update/changelog.dart';
import 'package:sip_mobile/core/update/firmware_service.dart';
import 'package:sip_mobile/core/update/update_service.dart';
import 'package:sip_mobile/l10n/app_localizations.dart';
import 'package:sip_mobile/state/controller_session.dart';
import 'package:sip_mobile/state/devices_model.dart';
import 'package:sip_mobile/state/firmware_model.dart';
import 'package:sip_mobile/state/update_model.dart';
import 'package:sip_mobile/ui/theme.dart';
import 'package:sip_mobile/ui/widgets/changelog_sheet.dart';

import 'fake_sip.dart';
import 'session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

Map<String, dynamic> rel(String v, List<String> commits) => {
      'version': v,
      'date': '2026-12-19',
      'changes': [
        for (final c in commits)
          {
            'type': c.split(':').first.replaceAll('!', ''),
            'text': c.split(': ').last,
            'breaking': c.split(':').first.endsWith('!'),
          },
      ],
    };

final history = {
  'releases': [
    rel('0.4.0', ['other: Avisos del controlador']),
    rel('0.6.0', ['feat: changelog en la app', 'fix: hora del controlador', 'feat!: nuevo formato']),
    rel('0.5.0', ['fix: reconexión BLE']),
    rel('0.5.1', ['docs: nada visible']),
  ],
};

void main() {
  group('Changelog', () {
    final log = Changelog.fromJson(history);

    test('sorts newest first and filters a range', () {
      expect(log.releases.map((r) => r.version), ['0.6.0', '0.5.1', '0.5.0', '0.4.0']);
      expect(log.between('0.4.0', '0.5.1').releases.map((r) => r.version), ['0.5.1', '0.5.0']);
      expect(log.between('v0.5.0+3').releases.map((r) => r.version), ['0.6.0', '0.5.1']);
      expect(log.between('demo').releases, hasLength(4));
      expect(log.between('0.6.0').isEmpty, isTrue);
    });

    test('groups changes, breaking ones first', () {
      final g = log.releases.first.groups;
      expect(g.map((e) => e.$1), [ChangeKind.breaking, ChangeKind.feature, ChangeKind.fix]);
      expect(g[1].$2.single.text, 'changelog en la app');
      expect(log.releases[2].changes.single.kind, ChangeKind.fix);
    });

    test('merges and round-trips', () {
      final a = Changelog.fromJson({'releases': [rel('1.1.0', ['feat: a'])]});
      final b = Changelog.fromJson({'releases': [rel('1.1.0', ['feat: other copy']), rel('1.0.1', ['fix: b'])]});
      final m = a.merge(b);
      expect(m.releases.map((r) => r.version), ['1.1.0', '1.0.1']);
      expect(m.releases.first.changes.single.text, 'a');
      expect(Changelog.parse(jsonEncode(m.toJson())).releases.last.changes.single.text, 'b');
      expect(Changelog.parse('<html>').isEmpty, isTrue);
      expect(Changelog.parse('[]').isEmpty, isTrue);
    });

    test('release notes in Markdown read as plain text', () {
      expect(plainNotes('### Novedades\n\n- **ble:** reconectar ([#4](https://x/4))\n'),
          'Novedades\n\n• ble: reconectar (#4)');
    });
  });

  group('downloads', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('cl'));
    tearDown(() => tmp.deleteSync(recursive: true));

    final pkg = List<int>.filled(1000, 7);
    MockClient github({bool withChangelog = true, bool online = true}) => MockClient((req) async {
          if (!online) throw const SocketException('offline');
          final u = req.url.toString();
          if (u.endsWith('/releases/latest')) {
            return http.Response(
                jsonEncode({
                  'tag_name': 'v0.6.0',
                  'body': '### Novedades',
                  'assets': [
                    {'name': 'sip-0.6.0.tar.gz', 'browser_download_url': 'https://x/pkg', 'size': pkg.length,
                     'digest': 'sha256:${sha256.convert(pkg)}'},
                    {'name': 'sip-riego-0.6.0.apk', 'browser_download_url': 'https://x/apk', 'size': 1},
                    if (withChangelog) {'name': 'changelog.json', 'browser_download_url': 'https://x/changelog'},
                  ],
                }),
                200);
          }
          if (u == 'https://x/pkg') return http.Response.bytes(pkg, 200);
          if (u == 'https://x/changelog') return http.Response.bytes(utf8.encode(jsonEncode(history)), 200);
          return http.Response('', 404);
        });

    test('the app update brings its changelog', () async {
      final svc = UpdateService(client: github());
      final r = (await svc.latest())!;
      expect(r.changelogUrl, 'https://x/changelog');
      expect((await svc.changelog(r)).releases.first.version, '0.6.0');
      final old = (await UpdateService(client: github(withChangelog: false)).latest())!;
      expect((await svc.changelog(old)).isEmpty, isTrue);
    });

    test('the SIP package keeps its changelog on the phone', () async {
      final m = FirmwareModel(service: FirmwareService(client: github(), dir: () async => tmp));
      await m.init();
      expect(m.package!.version, '0.6.0');
      expect(m.changelog.releases.first.version, '0.6.0');

      final offline = FirmwareModel(service: FirmwareService(client: github(online: false), dir: () async => tmp));
      await offline.init();
      expect(offline.package!.changelogUrl, 'https://x/changelog');
      expect(offline.changelog.between('0.5.0', '0.6.0').releases.map((r) => r.version), ['0.6.0', '0.5.1']);
    });
  });

  test('the session asks the controller and fills gaps from the phone', () async {
    final fake = FakeSip()
      ..fwv = '0.6.0'
      ..changelog = {'releases': [rel('0.6.0', ['feat: desde el controlador'])]};
    final s = ControllerSession(
        profile: DeviceProfile(key: 'k', name: 'Farm'),
        kind: TransportKind.wifi,
        devices: DevicesModel(MemoryDeviceStore(), MemoryConfigStore()),
        configs: MemoryConfigStore(),
        transportFactory: () => fake);
    await s.connect();
    final log = await s.changelog('0.4.0', '0.6.0', fallback: Changelog.fromJson(history));
    final asked = fake.requests.lastWhere((r) => r.path == '/api/v1/changelog');
    expect(asked.query['since'], '0.4.0');
    expect(asked.query['until'], '0.6.0');
    expect(log.releases.map((r) => r.version), ['0.6.0', '0.5.1', '0.5.0']);
    expect(log.releases.first.changes.single.text, 'desde el controlador');

    fake.changelog = null; // older SIP: only the phone's copy
    await s.connect();
    expect((await s.changelog('0.5.0', '0.6.0', fallback: Changelog.fromJson(history))).releases, hasLength(2));
    s.dispose();
  });

  group('what is new in the app', () {
    UpdateModel model(String current) =>
        UpdateModel(supported: false, loadChangelog: () async => jsonEncode(history))..currentVersion = current;

    test('after an update: every version since the last one seen, once', () async {
      SharedPreferences.setMockInitialValues({UpdateModel.seenKey: '0.4.0'});
      final u = model('0.6.0');
      await u.loadWhatsNew();
      expect(u.whatsNew.releases.map((r) => r.version), ['0.6.0', '0.5.1', '0.5.0']);
      await u.markWhatsNewSeen();
      expect(u.whatsNew.isEmpty, isTrue);
      final again = model('0.6.0');
      await again.loadWhatsNew();
      expect(again.whatsNew.hasChanges, isFalse);
    });

    test('first run: only this version', () async {
      SharedPreferences.setMockInitialValues({});
      final u = model('0.6.0');
      await u.loadWhatsNew();
      expect(u.whatsNew.releases.map((r) => r.version), ['0.6.0']);
    });

    test('nothing visible: nothing to show, and remembered', () async {
      SharedPreferences.setMockInitialValues({UpdateModel.seenKey: '0.5.0'});
      final u = model('0.5.1');
      await u.loadWhatsNew();
      expect(u.whatsNew.hasChanges, isFalse);
      expect((await SharedPreferences.getInstance()).getString(UpdateModel.seenKey), '0.5.1');
    });
  });

  testWidgets('the sheet lists changes by kind', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildSipTheme(Brightness.light),
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: ChangelogView(title: 'Novedades', log: Future.value(Changelog.fromJson(history).between('0.4.0'))),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Versión 0.6.0'), findsOneWidget);
    expect(find.text('Cambios importantes'), findsOneWidget);
    expect(find.text('Changelog en la app'), findsOneWidget);
    expect(find.text('Versión 0.5.1'), findsNothing); // nothing users would notice
  });
}
