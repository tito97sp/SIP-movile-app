import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sip_mobile/core/update/update_service.dart';

void main() {
  test('version comparison', () {
    expect(UpdateService.compare('v1.2.0', '1.1.9'), greaterThan(0));
    expect(UpdateService.compare('1.10.0', '1.9.0'), greaterThan(0));
    expect(UpdateService.compare('1.0.0', '1.0.0+7'), 0);
    expect(UpdateService.compare('1.0', '1.0.0'), 0);
    expect(UpdateService.compare('1.0.0-beta', '1.0.0'), lessThan(0));
    expect(UpdateService.compare('1.0.1-beta', '1.0.0'), greaterThan(0));
    expect(UpdateService.compare('0.9.9', '1.0.0'), lessThan(0));
  });

  test('parses the latest release and its APK', () async {
    late Uri asked;
    final client = MockClient((req) async {
      asked = req.url;
      return http.Response(
          jsonEncode({
            'tag_name': 'v1.3.0',
            'body': 'Novedades',
            'assets': [
              {'name': 'notes.txt', 'browser_download_url': 'x'},
              {'name': 'sip-riego-1.3.0.apk', 'browser_download_url': 'https://example/apk',
               'size': 123, 'digest': 'sha256:abcd'},
            ],
          }),
          200);
    });
    final r = (await UpdateService(client: client, repo: 'o/r').latest())!;
    expect(asked.path, '/repos/o/r/releases/latest');
    expect(r.version, '1.3.0');
    expect(r.apkUrl, 'https://example/apk');
    expect(r.sha256, 'abcd');
    expect(r.notes, 'Novedades');
  });

  test('no release, or no APK in it, means no update', () async {
    expect(await UpdateService(client: MockClient((_) async => http.Response('', 404))).latest(), isNull);
    final noApk = MockClient((_) async => http.Response(jsonEncode({'tag_name': 'v2.0.0', 'assets': []}), 200));
    expect(await UpdateService(client: noApk).latest(), isNull);
  });

  test('server errors are reported', () async {
    final c = MockClient((_) async => http.Response('rate limited', 403));
    expect(UpdateService(client: c).latest(), throwsA(isA<http.ClientException>()));
  });
}
