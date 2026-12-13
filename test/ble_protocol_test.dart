import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/protocol/ble_protocol.dart';

void main() {
  test('encoding matches the Python bridge byte for byte', () {
    final packets = encodeMessage({'t': 'hello'}, 3, 5);
    expect(packets.map((p) => p.toList()).toList(), [
      [3, 123, 34, 116, 34, 58],
      [3, 34, 104, 101, 108, 108],
      [131, 111, 34, 125],
    ]);
  });

  test('HMAC matches the Python bridge', () {
    expect(authMac('123456', '00112233445566778899aabbccddeeff'),
        '659eecc469be2ed876992f478a9d939c1f0b281f68d6445e9352b154eae58e14');
  });

  test('round trip of a large unicode message', () {
    final msg = {'t': 'res', 'b': 'riego ñandú ' * 300};
    final packets = encodeMessage(msg, 130, 20); // seq wraps to 2
    expect(packets.every((p) => p.length <= 21), isTrue);
    expect(packets.last[0], 0x80 | 2);
    final r = Reassembler();
    Map<String, dynamic>? out;
    for (final p in packets) {
      out = r.feed(p);
    }
    expect(out, msg);
  });

  test('a new sequence discards an unfinished message', () {
    final r = Reassembler();
    r.feed(encodeMessage({'a': 1}, 1, 3).first);
    Map<String, dynamic>? out;
    for (final p in encodeMessage({'b': 2}, 2, 3)) {
      out = r.feed(p);
    }
    expect(out, {'b': 2});
  });

  test('oversized and non-object messages are rejected', () {
    final r = Reassembler(maxBytes: 10);
    expect(() => encodeMessage({'x': 'y' * 40}, 1, 4).forEach(r.feed), throwsFormatException);
    final r2 = Reassembler();
    expect(() => encodeMessage({'x': 1}, 1, 50).forEach((p) {
          // Replace payload by a JSON array.
          r2.feed([p[0], ...'[1]'.codeUnits]);
        }), throwsFormatException);
  });
}
