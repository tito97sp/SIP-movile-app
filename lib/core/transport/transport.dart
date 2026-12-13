/// A request to the SIP web server, independent of the link (Wi-Fi or BLE).
library;

enum TransportKind { wifi, ble }

class SipRequest {
  const SipRequest(this.path,
      {this.method = 'GET', this.query = const {}, this.body, this.contentType});

  final String method;
  final String path;
  final Map<String, String> query;
  final String? body;
  final String? contentType;

  SipRequest withQuery(Map<String, String> extra) => SipRequest(path,
      method: method, query: {...query, ...extra}, body: body, contentType: contentType);
}

class SipResponse {
  const SipResponse(this.status, this.body, {this.contentType = '', this.location = ''});

  final int status;
  final String body;
  final String contentType;
  final String location;

  bool get isRedirect => status >= 300 && status < 400;
  bool get isLoginRequired =>
      status == 401 || (isRedirect && location.contains('/login'));
  bool get isOk => (status >= 200 && status < 300) || (isRedirect && !isLoginRequired);
}

enum TransportError {
  unreachable,
  timeout,
  bluetoothOff,
  deviceNotFound,
  badPin,
  pinLocked,
  protocol,
  permissionDenied,

  /// The phone could not join the controller's hotspot (detail = SSID).
  wifiNotJoined,
}

class TransportException implements Exception {
  const TransportException(this.error, [this.detail = '']);

  final TransportError error;
  final String detail;

  @override
  String toString() => 'TransportException($error${detail.isEmpty ? '' : ': $detail'})';
}

/// One link to one controller. Implementations serialise requests.
abstract class SipTransport {
  TransportKind get kind;

  /// Opens the link (joins hotspot / connects + authenticates BLE).
  Future<void> connect();

  Future<SipResponse> send(SipRequest request);

  Future<void> close();

  /// Emits when the link drops unexpectedly.
  Stream<void> get onDisconnected;
}
