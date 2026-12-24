import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sip_mobile/core/model/device_profile.dart';
import 'package:sip_mobile/core/transport/transport.dart';
import 'package:sip_mobile/core/update/firmware_service.dart';
import 'package:sip_mobile/state/controller_session.dart';
import 'package:sip_mobile/state/devices_model.dart';
import 'package:sip_mobile/state/firmware_model.dart';

import 'fake_sip.dart';
import 'session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

void main() {
  late Directory tmp;
  final pkgBytes = List<int>.generate(70000, (i) => i * 7 % 251);
  final pkgSha = sha256.convert(pkgBytes).toString();

  setUp(() => tmp = Directory.systemTemp.createTempSync('fw'));
  tearDown(() => tmp.deleteSync(recursive: true));

  MockClient github(String tag, {String? digest}) => MockClient((req) async {
        if (req.url.path.endsWith('/releases/latest')) {
          return http.Response(
              jsonEncode({
                'tag_name': tag,
                'body': 'Notas',
                'assets': [
                  {'name': 'other.zip', 'browser_download_url': 'https://x/other'},
                  {
                    'name': 'sip-${tag.substring(1)}.tar.gz',
                    'browser_download_url': 'https://x/pkg',
                    'size': pkgBytes.length,
                    'digest': 'sha256:${digest ?? pkgSha}',
                  },
                ],
              }),
              200);
        }
        if (req.url.toString() == 'https://x/pkg') return http.Response.bytes(pkgBytes, 200);
        return http.Response('', 404);
      });

  group('FirmwareService', () {
    test('finds, downloads and keeps the latest package', () async {
      final svc = FirmwareService(client: github('v4.1.62'), repo: 'o/r', dir: () async => tmp);
      final latest = (await svc.latest())!;
      expect(latest.version, '4.1.62');
      expect(latest.sha256, pkgSha);
      final stored = await svc.download(latest);
      expect(File(stored.path).readAsBytesSync(), pkgBytes);
      expect((await svc.stored())!.version, '4.1.62');
    });

    test('rejects a package with the wrong checksum', () async {
      final svc = FirmwareService(client: github('v4.1.62', digest: '0' * 64), dir: () async => tmp);
      await expectLater(svc.download((await svc.latest())!), throwsFormatException);
      expect(await svc.stored(), isNull);
    });

    test('model downloads only newer versions and compares with controllers', () async {
      final m = FirmwareModel(service: FirmwareService(client: github('v4.1.62'), dir: () async => tmp));
      await m.init();
      expect(m.stage, FirmwareStage.ready);
      expect(m.isNewerThan('4.1.60'), isTrue);
      expect(m.isNewerThan('4.1.62'), isFalse);
      expect(m.isNewerThan(''), isFalse);
    });

    test('offline start keeps the stored package without error', () async {
      await FirmwareService(client: github('v4.1.62'), dir: () async => tmp).download(
          (await FirmwareService(client: github('v4.1.62'), dir: () async => tmp).latest())!);
      final m = FirmwareModel(
          service: FirmwareService(client: MockClient((_) async => throw const SocketException('offline')),
              dir: () async => tmp));
      await m.init();
      expect(m.stage, FirmwareStage.ready);
      expect(m.package!.version, '4.1.62');
    });
  });

  group('session', () {
    late DevicesModel devices;
    setUp(() {
      devices = DevicesModel(MemoryDeviceStore(), MemoryConfigStore());
      ControllerSession.restartGrace = Duration.zero;
      ControllerSession.retryDelay = Duration.zero;
    });

    ControllerSession session(FakeSip fake) => ControllerSession(
        profile: DeviceProfile(key: 'k', name: 'Farm'),
        kind: TransportKind.wifi,
        devices: devices,
        configs: MemoryConfigStore(),
        transportFactory: () => fake);

    int nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

    test('sets a wrong controller clock from the phone', () async {
      final fake = FakeSip()
        ..updateApi = true
        ..clockUtc = nowSec() - 3 * 3600;
      final s = session(fake);
      await s.connect();
      expect(fake.clockSetTo, closeTo(nowSec(), 2));
      expect(s.clockCorrected!.inMinutes, closeTo(180, 1));
      s.dispose();
    });

    test('leaves a correct clock alone, and waits while a station runs', () async {
      final ok = FakeSip()
        ..updateApi = true
        ..clockUtc = nowSec() - 5;
      final s1 = session(ok);
      await s1.connect();
      expect(ok.clockSetTo, isNull);
      s1.dispose();

      final busy = FakeSip()
        ..updateApi = true
        ..clockUtc = nowSec() - 600
        ..statusOverride = {0: {'status': 'on', 'remaining': 300}};
      final s2 = session(busy);
      await s2.connect();
      expect(busy.clockSetTo, isNull);
      busy.statusOverride = {};
      await s2.refreshStatus();
      await Future<void>.delayed(Duration.zero);
      expect(busy.clockSetTo, isNotNull);
      s2.dispose();
    });

    test('uploads, installs and checks the new version', () async {
      final f = File('${tmp.path}/sip.tar.gz')..writeAsBytesSync(pkgBytes);
      final fake = FakeSip()
        ..updateApi = true
        ..fwv = '4.1.60'
        ..fwvAfterApply = '4.1.62';
      final s = session(fake);
      await s.connect();
      await s.installPackage(
          FirmwarePackage(version: '4.1.62', sha256: pkgSha, size: pkgBytes.length, path: f.path));
      expect(s.packageError, '');
      expect(s.packageStage, PackageStage.done);
      expect(fake.upload, pkgBytes);
      expect(fake.applied, 1);
      expect(s.bridge!.firmware, '4.1.62');
      expect(s.state, SessionState.connected);
      expect(s.busy, isFalse);
      s.dispose();
    });

    test('the controller can be used during the upload, not while it restarts', () async {
      final f = File('${tmp.path}/sip.tar.gz')..writeAsBytesSync(pkgBytes);
      final chunk = Completer<void>(), apply = Completer<void>();
      final fake = FakeSip()
        ..updateApi = true
        ..fwv = '4.1.60'
        ..fwvAfterApply = '4.1.62';
      fake.before = (r) async {
        if (r.path == '/api/v1/update/chunk') await chunk.future;
        if (r.path == '/api/v1/update/apply') await apply.future;
      };
      final s = session(fake);
      await s.connect();
      final installing = s.installPackage(
          FirmwarePackage(version: '4.1.62', sha256: pkgSha, size: pkgBytes.length, path: f.path));
      while (!fake.requests.any((r) => r.path == '/api/v1/update/chunk')) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(s.packageStage, PackageStage.uploading);
      expect(s.busy, isFalse);
      await s.run((api) => api.setRainDelay(5));
      expect(fake.rd, 5);

      chunk.complete();
      while (fake.requests.last.path != '/api/v1/update/apply') {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(s.busy, isTrue);
      await expectLater(s.run((api) => api.setRainDelay(0)), throwsA(isA<ControllerRestartingException>()));
      apply.complete();
      await installing;
      expect(s.packageStage, PackageStage.done);
      expect(s.busy, isFalse);
      s.dispose();
    });

    test('reconnects and resumes when the link drops during the upload', () async {
      final f = File('${tmp.path}/sip.tar.gz')..writeAsBytesSync(pkgBytes);
      var drops = 2;
      final fake = FakeSip()
        ..updateApi = true
        ..fwv = '4.1.60'
        ..fwvAfterApply = '4.1.62';
      fake.before = (r) async {
        if (r.path == '/api/v1/update/chunk' && drops > 0) {
          drops--;
          fake.dropLink();
          await Future<void>.delayed(Duration.zero);
          throw const TransportException(TransportError.unreachable);
        }
      };
      final s = session(fake);
      await s.connect();
      await s.installPackage(
          FirmwarePackage(version: '4.1.62', sha256: pkgSha, size: pkgBytes.length, path: f.path));
      expect(s.packageError, '');
      expect(s.packageStage, PackageStage.done);
      expect(fake.upload, pkgBytes);
      s.dispose();
    });

    test('gives up on a dead link without closing the controller', () async {
      final f = File('${tmp.path}/sip.tar.gz')..writeAsBytesSync(pkgBytes);
      final fake = FakeSip()
        ..updateApi = true
        ..fwv = '4.1.60';
      final s = session(fake);
      await s.connect();
      fake.before = (_) async => throw const TransportException(TransportError.unreachable);
      await s.installPackage(
          FirmwarePackage(version: '4.1.62', sha256: pkgSha, size: pkgBytes.length, path: f.path));
      expect(s.packageStage, PackageStage.failed);
      expect(s.state, SessionState.disconnected);
      expect(s.busy, isFalse);
      s.dispose();
    });

    test('reports an install that did not change the version', () async {
      final f = File('${tmp.path}/sip.tar.gz')..writeAsBytesSync(pkgBytes);
      final fake = FakeSip()
        ..updateApi = true
        ..fwv = '4.1.60'
        ..fwvAfterApply = '4.1.60';
      final s = session(fake);
      await s.connect();
      await s.installPackage(
          FirmwarePackage(version: '4.1.62', sha256: pkgSha, size: pkgBytes.length, path: f.path));
      expect(s.packageStage, PackageStage.failed);
      expect(s.packageError, contains('4.1.60'));
      s.dispose();
    });
  });
}
