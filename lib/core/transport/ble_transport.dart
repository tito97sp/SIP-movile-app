import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../protocol/ble_protocol.dart';
import '../protocol/bridge_client.dart';
import 'transport.dart';

/// Tunnels SIP HTTP requests over Bluetooth Low Energy through the
/// `mobile_bridge` plugin running on the Raspberry Pi.
class BleTransport implements SipTransport {
  BleTransport({
    required this.bleName,
    required this.deviceId,
    required this.pin,
    this.knownRemoteId,
    this.onRemoteIdLearned,
  });

  /// Advertised name, e.g. `SIP-a1b2c3`.
  final String bleName;

  /// Bridge device id (from the QR code). Empty = accept any SIP bridge.
  final String deviceId;
  final String pin;

  /// Platform id from a previous connection: skips scanning.
  final String? knownRemoteId;
  final void Function(String remoteId)? onRemoteIdLearned;

  static const _scanTimeout = Duration(seconds: 10);

  BluetoothDevice? _device;
  BridgeClient? _client;
  final _disconnected = StreamController<void>.broadcast();
  StreamSubscription<BluetoothConnectionState>? _stateSub;
  bool _closing = false;

  @override
  TransportKind get kind => TransportKind.ble;

  @override
  Stream<void> get onDisconnected => _disconnected.stream;

  @override
  Future<void> connect() async {
    if (!await FlutterBluePlus.isSupported) {
      throw const TransportException(TransportError.bluetoothOff, 'not supported');
    }
    final state = await FlutterBluePlus.adapterState
        .where((s) => s != BluetoothAdapterState.unknown)
        .first
        .timeout(const Duration(seconds: 3), onTimeout: () => BluetoothAdapterState.off);
    if (state != BluetoothAdapterState.on) {
      throw const TransportException(TransportError.bluetoothOff);
    }

    final device = await _findDevice();
    _device = device;
    try {
      await device.connect(timeout: const Duration(seconds: 15));
    } on FlutterBluePlusException catch (e) {
      throw TransportException(TransportError.unreachable, e.description ?? '$e');
    } on TimeoutException {
      throw const TransportException(TransportError.timeout);
    }

    _stateSub = device.connectionState.listen((s) {
      if (s == BluetoothConnectionState.disconnected && !_closing) _disconnected.add(null);
    });

    final services = await device.discoverServices();
    final service = services.where((s) => s.uuid == Guid(bleServiceUuid)).firstOrNull;
    if (service == null) {
      await device.disconnect();
      throw const TransportException(TransportError.protocol, 'SIP bridge service not found');
    }
    BluetoothCharacteristic char(String uuid) =>
        service.characteristics.firstWhere((c) => c.uuid == Guid(uuid));
    final tx = char(bleTxUuid);
    final link = _GattLink(device, char(bleRxUuid), tx);
    _client = BridgeClient(link, pin: pin, deviceId: deviceId);
    await tx.setNotifyValue(true);

    onRemoteIdLearned?.call(device.remoteId.str);
    await _client!.authenticate();
  }

  Future<BluetoothDevice> _findDevice() async {
    if (knownRemoteId != null && knownRemoteId!.isNotEmpty) {
      return BluetoothDevice.fromId(knownRemoteId!);
    }
    final completer = Completer<BluetoothDevice>();
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final adv = r.advertisementData;
        final nameMatch = adv.advName == bleName || r.device.platformName == bleName;
        final serviceMatch = adv.serviceUuids.contains(Guid(bleServiceUuid));
        if ((nameMatch || (serviceMatch && deviceId.isEmpty)) && !completer.isCompleted) {
          completer.complete(r.device);
        }
      }
    });
    try {
      await FlutterBluePlus.startScan(timeout: _scanTimeout);
      return await completer.future.timeout(_scanTimeout + const Duration(seconds: 1));
    } on TimeoutException {
      throw const TransportException(TransportError.deviceNotFound);
    } finally {
      await sub.cancel();
      await FlutterBluePlus.stopScan();
    }
  }

  @override
  Future<SipResponse> send(SipRequest r) async {
    final client = _client;
    if (client == null) throw const TransportException(TransportError.unreachable);
    try {
      return await client.send(r);
    } on FlutterBluePlusException catch (e) {
      throw TransportException(TransportError.unreachable, e.description ?? '$e');
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _stateSub?.cancel();
    await _client?.close();
    await _device?.disconnect();
    await _disconnected.close();
  }
}

class _GattLink implements PacketLink {
  _GattLink(this.device, this.rx, this.tx);

  final BluetoothDevice device;
  final BluetoothCharacteristic rx;
  final BluetoothCharacteristic tx;

  /// ATT payload is MTU - 3; one more byte for our header.
  @override
  int get maxChunk => (device.mtuNow - 4).clamp(19, 508);

  @override
  Future<void> write(Uint8List packet) => rx.write(packet, withoutResponse: false);

  @override
  Stream<List<int>> get packets => tx.onValueReceived;
}
