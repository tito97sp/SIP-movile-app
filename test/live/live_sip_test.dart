// Live tests against a running SIP with the mobile_bridge plugin.
// Skipped unless SIP_LIVE_HTTP is set. See docs/testing.md:
//
//   SIP_LIVE_HTTP=127.0.0.1:8080 SIP_LIVE_SIM=127.0.0.1:9999 SIP_LIVE_PIN=123456 \
//     flutter test test/live
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sip_mobile/core/protocol/bridge_client.dart';
import 'package:sip_mobile/core/transport/http_transport.dart';
import 'package:sip_mobile/core/transport/transport.dart';

import '../support/scenario.dart';

/// [len:2][packet] framing over TCP, like tests/ble_socket_sim.py.
class SocketLink implements PacketLink {
  SocketLink(this.socket) {
    socket.listen((data) {
      _buf.add(data);
      var bytes = _buf.toBytes();
      while (bytes.length >= 2) {
        final n = (bytes[0] << 8) | bytes[1];
        if (bytes.length < 2 + n) break;
        _packets.add(bytes.sublist(2, 2 + n));
        bytes = bytes.sublist(2 + n);
      }
      _buf
        ..clear()
        ..add(bytes);
    });
  }

  final Socket socket;
  final _buf = BytesBuilder();
  final _packets = StreamController<List<int>>.broadcast();

  @override
  int get maxChunk => 180;

  @override
  Stream<List<int>> get packets => _packets.stream;

  @override
  Future<void> write(Uint8List packet) async {
    socket.add([packet.length >> 8, packet.length & 0xFF, ...packet]);
    await socket.flush();
  }
}

class SimTransport implements SipTransport {
  SimTransport(this.host, this.port, this.pin);
  final String host;
  final int port;
  final String pin;
  late Socket _socket;
  late BridgeClient client;

  @override
  TransportKind get kind => TransportKind.ble;
  @override
  Stream<void> get onDisconnected => const Stream.empty();

  @override
  Future<void> connect() async {
    _socket = await Socket.connect(host, port);
    client = BridgeClient(SocketLink(_socket), pin: pin);
    await client.authenticate();
  }

  @override
  Future<SipResponse> send(SipRequest r) => client.send(r);

  @override
  Future<void> close() async {
    await client.close();
    await _socket.close();
  }
}

(String, int) hostPort(String v) {
  final i = v.lastIndexOf(':');
  return (v.substring(0, i), int.parse(v.substring(i + 1)));
}

void main() {
  final http = Platform.environment['SIP_LIVE_HTTP'];
  final sim = Platform.environment['SIP_LIVE_SIM'];
  final pin = Platform.environment['SIP_LIVE_PIN'] ?? '123456';

  test('HTTP transport against live SIP', () async {
    final (h, p) = hostPort(http!);
    await scenario(HttpTransport(host: h, port: p), 'wifi');
  }, skip: http == null ? 'SIP_LIVE_HTTP not set' : false, timeout: const Timeout(Duration(minutes: 2)));

  test('BLE protocol (socket simulator) against live SIP', () async {
    final (h, p) = hostPort(sim!);
    await scenario(SimTransport(h, p, pin), 'ble');
  }, skip: sim == null ? 'SIP_LIVE_SIM not set' : false, timeout: const Timeout(Duration(minutes: 2)));

  test('BLE protocol rejects a wrong PIN', () async {
    final (h, p) = hostPort(sim!);
    await expectLater(SimTransport(h, p, '000000').connect(),
        throwsA(isA<TransportException>().having((e) => e.error, 'error', TransportError.badPin)));
  }, skip: sim == null ? 'SIP_LIVE_SIM not set' : false);
}
