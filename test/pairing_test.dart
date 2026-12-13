import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/model/pairing.dart';

void main() {
  test('parses the label produced by the mobile_bridge plugin', () {
    final p = PairingInfo.tryParse(
        'sipctl://pair?v=1&id=a1b2c3&n=Finca%20Norte&ble=SIP-a1b2c3&pin=042917'
        '&ssid=SIP-a1b2c3&psk=s3cr%26t&ip=10.42.0.1&port=8080')!;
    expect(p.deviceId, 'a1b2c3');
    expect(p.name, 'Finca Norte');
    expect(p.bleName, 'SIP-a1b2c3');
    expect(p.pin, '042917');
    expect(p.ssid, 'SIP-a1b2c3');
    expect(p.wifiPassword, 's3cr&t');
    expect(p.port, 8080);
    final profile = p.toProfile('k');
    expect(profile.hasBle, isTrue);
    expect(profile.hasWifi, isTrue);
  });

  test('BLE-only label without hotspot', () {
    final p = PairingInfo.tryParse('sipctl://pair?v=1&id=abc&n=X&pin=111111')!;
    expect(p.bleName, 'SIP-abc');
    expect(p.ip, '');
    expect(p.toProfile('k').hasWifi, isFalse);
  });

  test('rejects other codes and future versions', () {
    expect(PairingInfo.tryParse('https://example.com'), isNull);
    expect(PairingInfo.tryParse('sipctl://pair?v=2&id=a&pin=1'), isNull);
    expect(PairingInfo.tryParse('sipctl://pair?v=1'), isNull);
    expect(PairingInfo.tryParse('garbage'), isNull);
  });
}
