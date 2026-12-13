import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'transport.dart';

/// Talks HTTP to SIP on the local network (normally the Pi's own hotspot).
class HttpTransport implements SipTransport {
  HttpTransport({required this.host, this.port = 80, this.onConnect, http.Client? client})
      : _client = client ?? http.Client();

  final String host;
  final int port;

  /// Optional hook run before the first request (e.g. join the hotspot).
  final Future<void> Function()? onConnect;
  final http.Client _client;
  final _disconnected = StreamController<void>.broadcast();

  static const timeout = Duration(seconds: 12);

  @override
  TransportKind get kind => TransportKind.wifi;

  @override
  Stream<void> get onDisconnected => _disconnected.stream;

  Uri _uri(SipRequest r) => Uri(
        scheme: 'http',
        host: host,
        port: port,
        path: r.path,
        queryParameters: r.query.isEmpty ? null : r.query,
      );

  @override
  Future<void> connect() async {
    await onConnect?.call();
    // Reachability check: /api/v1/info needs no login; fall back to /jo.
    final res = await send(const SipRequest('/api/v1/info'));
    if (res.status == 404) await send(const SipRequest('/jo'));
  }

  @override
  Future<SipResponse> send(SipRequest r) async {
    final req = http.Request(r.method, _uri(r))..followRedirects = false;
    if (r.body != null) {
      req.body = r.body!;
      if (r.contentType != null) req.headers['Content-Type'] = r.contentType!;
    }
    try {
      final streamed = await _client.send(req).timeout(timeout);
      final res = await http.Response.fromStream(streamed).timeout(timeout);
      return SipResponse(res.statusCode, res.body,
          contentType: res.headers['content-type'] ?? '',
          location: res.headers['location'] ?? '');
    } on TimeoutException {
      throw const TransportException(TransportError.timeout);
    } on SocketException catch (e) {
      throw TransportException(TransportError.unreachable, e.message);
    } on http.ClientException catch (e) {
      throw TransportException(TransportError.unreachable, e.message);
    }
  }

  @override
  Future<void> close() async {
    _client.close();
    await _disconnected.close();
  }
}
