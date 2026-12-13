import 'dart:async';
import 'dart:typed_data';

import '../transport/transport.dart';
import 'ble_protocol.dart';

/// A packet pipe to the bridge (BLE characteristics in production,
/// a socket in tests).
abstract class PacketLink {
  /// Largest payload per packet, excluding the 1-byte header.
  int get maxChunk;
  Future<void> write(Uint8List packet);
  Stream<List<int>> get packets;
}

/// Bridge protocol client: authentication + request/response tunnelling.
class BridgeClient {
  BridgeClient(this.link, {required this.pin, this.deviceId = '', this.timeout = const Duration(seconds: 20)}) {
    _sub = link.packets.listen((packet) {
      try {
        final msg = _reassembler.feed(packet);
        if (msg != null) _incoming.add(msg);
      } on FormatException {
        // Corrupt message: the pending request will time out.
      }
    });
  }

  final PacketLink link;
  final String pin;
  final String deviceId;
  final Duration timeout;

  final _reassembler = Reassembler();
  final _incoming = StreamController<Map<String, dynamic>>.broadcast();
  late final StreamSubscription<List<int>> _sub;
  int _txSeq = 0;
  int _reqId = 0;
  Future<void> _queue = Future.value();

  /// Identity sent by the bridge in its challenge.
  String remoteDeviceId = '';
  String remoteName = '';

  Future<void> authenticate() async {
    final challenge = await _exchange({'t': 'hello'}, (m) => m['t'] == 'challenge');
    remoteDeviceId = challenge['id'] as String? ?? '';
    remoteName = challenge['name'] as String? ?? '';
    if (deviceId.isNotEmpty && remoteDeviceId != deviceId) {
      throw TransportException(TransportError.protocol, 'unexpected device $remoteDeviceId');
    }
    final res = await _exchange(
        {'t': 'auth', 'mac': authMac(pin, challenge['nonce'] as String)}, (m) => m['t'] == 'auth');
    if (res['ok'] != true) {
      throw TransportException(
          res['e'] == 'locked' ? TransportError.pinLocked : TransportError.badPin, '${res['retry'] ?? ''}');
    }
  }

  Future<SipResponse> send(SipRequest r) async {
    final id = ++_reqId;
    final reply = await _exchange({
      't': 'req',
      'id': id,
      'm': r.method,
      'p': r.path,
      'q': r.query,
      if (r.body != null) 'b': r.body,
      if (r.contentType != null) 'ct': r.contentType,
    }, (m) => m['id'] == id && (m['t'] == 'res' || m['t'] == 'err'));
    if (reply['t'] == 'err') {
      final e = reply['e'];
      throw TransportException(
          e == 'upstream' ? TransportError.unreachable : TransportError.protocol, '$e');
    }
    return SipResponse(reply['s'] as int, reply['b'] as String? ?? '',
        contentType: reply['ct'] as String? ?? '', location: reply['loc'] as String? ?? '');
  }

  /// Sends one message and waits for the first reply matching [isReply].
  /// Calls are serialised so replies cannot be confused.
  Future<Map<String, dynamic>> _exchange(
      Map<String, dynamic> msg, bool Function(Map<String, dynamic>) isReply) {
    final result = _queue.then((_) async {
      final reply = _incoming.stream.firstWhere(isReply).timeout(timeout);
      for (final p in encodeMessage(msg, _txSeq, link.maxChunk)) {
        await link.write(p);
      }
      _txSeq = (_txSeq + 1) & 0x7F;
      try {
        return await reply;
      } on TimeoutException {
        throw const TransportException(TransportError.timeout);
      }
    });
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> close() async {
    await _sub.cancel();
    await _incoming.close();
  }
}
