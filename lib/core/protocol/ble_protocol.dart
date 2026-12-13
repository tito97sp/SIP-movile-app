/// BLE link protocol shared with the SIP `mobile_bridge` plugin
/// (SIP repo: plugins/_ble_bridge.py, docs/ble-protocol.md).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const int bleApiVersion = 1;
const String bleServiceUuid = '5f1e0001-8c2b-4e6a-9d2e-51b0e1a7c0de';
const String bleRxUuid = '5f1e0002-8c2b-4e6a-9d2e-51b0e1a7c0de'; // phone -> Pi
const String bleTxUuid = '5f1e0003-8c2b-4e6a-9d2e-51b0e1a7c0de'; // Pi -> phone
const String bleInfoUuid = '5f1e0004-8c2b-4e6a-9d2e-51b0e1a7c0de';

const int _finalFlag = 0x80;
const int _seqMask = 0x7F;
const int maxMessageBytes = 256 * 1024;

/// Splits [message] into packets of at most `chunkSize + 1` bytes.
List<Uint8List> encodeMessage(Map<String, dynamic> message, int seq, int chunkSize) {
  if (chunkSize < 1) throw ArgumentError.value(chunkSize, 'chunkSize');
  final data = utf8.encode(jsonEncode(message));
  final s = seq & _seqMask;
  final packets = <Uint8List>[];
  var start = 0;
  do {
    final end = (start + chunkSize) < data.length ? start + chunkSize : data.length;
    final last = end >= data.length;
    final p = Uint8List(1 + end - start);
    p[0] = s | (last ? _finalFlag : 0);
    p.setRange(1, p.length, data, start);
    packets.add(p);
    start = end;
  } while (start < data.length);
  return packets;
}

/// Reassembles packets into JSON messages.
class Reassembler {
  Reassembler({this.maxBytes = maxMessageBytes});

  final int maxBytes;
  int? _seq;
  final BytesBuilder _buf = BytesBuilder(copy: false);

  /// Returns the complete message, or null while more packets are expected.
  /// Throws [FormatException] for malformed data.
  Map<String, dynamic>? feed(List<int> packet) {
    if (packet.isEmpty) return null;
    final header = packet[0];
    final seq = header & _seqMask;
    if (_seq != null && seq != _seq) _buf.clear();
    _seq = seq;
    _buf.add(packet.sublist(1));
    if (_buf.length > maxBytes) {
      _buf.clear();
      _seq = null;
      throw const FormatException('message too large');
    }
    if (header & _finalFlag == 0) return null;
    final raw = _buf.takeBytes();
    _seq = null;
    final decoded = jsonDecode(utf8.decode(raw));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('message must be a JSON object');
    }
    return decoded;
  }
}

/// HMAC-SHA256(key = PIN, message = nonce bytes) as lower-case hex.
String authMac(String pin, String nonceHex) {
  final nonce = <int>[
    for (var i = 0; i + 1 < nonceHex.length; i += 2)
      int.parse(nonceHex.substring(i, i + 2), radix: 16),
  ];
  return Hmac(sha256, utf8.encode(pin)).convert(nonce).toString();
}
