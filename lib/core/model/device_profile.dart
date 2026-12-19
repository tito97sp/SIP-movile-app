import '../transport/transport.dart';

/// A saved controller. Secrets (pin, wifi password, passphrase) are kept in
/// secure storage, not in this object's JSON (see DeviceStore).
class DeviceProfile {
  DeviceProfile({
    required this.key,
    required this.name,
    this.deviceId = '',
    this.bleName = '',
    this.bleRemoteId = '',
    this.ssid = '',
    this.ip = '10.42.0.1',
    this.port = 80,
    this.lastTransport,
    this.eventsLog = '',
    this.lastEventId = 0,
    this.pin = '',
    this.wifiPassword = '',
    this.passphrase = '',
  });

  /// Local unique key.
  final String key;
  String name;
  String deviceId;
  String bleName;
  String bleRemoteId;
  String ssid;
  String ip;
  int port;
  TransportKind? lastTransport;

  /// Controller journal already shown to the user (see ControllerEvent).
  String eventsLog;
  int lastEventId;

  // secrets
  String pin;
  String wifiPassword;
  String passphrase;

  bool get hasWifi => ip.isNotEmpty;
  bool get hasBle => bleName.isNotEmpty && pin.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'deviceId': deviceId,
        'bleName': bleName,
        'bleRemoteId': bleRemoteId,
        'ssid': ssid,
        'ip': ip,
        'port': port,
        'lastTransport': lastTransport?.name,
        'eventsLog': eventsLog,
        'lastEventId': lastEventId,
      };

  factory DeviceProfile.fromJson(Map<String, dynamic> j) => DeviceProfile(
        key: j['key'] as String,
        name: j['name'] as String? ?? 'SIP',
        deviceId: j['deviceId'] as String? ?? '',
        bleName: j['bleName'] as String? ?? '',
        bleRemoteId: j['bleRemoteId'] as String? ?? '',
        ssid: j['ssid'] as String? ?? '',
        ip: j['ip'] as String? ?? '',
        port: (j['port'] as num?)?.toInt() ?? 80,
        lastTransport: TransportKind.values
            .where((t) => t.name == j['lastTransport'])
            .firstOrNull,
        eventsLog: j['eventsLog'] as String? ?? '',
        lastEventId: (j['lastEventId'] as num?)?.toInt() ?? 0,
      );
}
