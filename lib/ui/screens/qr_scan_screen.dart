import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/model/pairing.dart';
import '../../state/devices_model.dart';
import '../util.dart';
import 'device_form_screen.dart';

/// Scans the QR label printed by the SIP Mobile App Bridge plugin.
/// Works fully offline (on-device barcode detection).
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _handled = false;
  String? _lastBad;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final text = b.rawValue;
      if (text == null) continue;
      final info = PairingInfo.tryParse(text);
      if (info == null) {
        if (_lastBad != text) {
          _lastBad = text;
          toast(context, context.l.notSipQr);
        }
        continue;
      }
      _handled = true;
      final devices = context.read<DevicesModel>();
      final existing = devices.findByDeviceId(info.deviceId);
      final profile = info.toProfile(existing?.key ?? DevicesModel.newKey());
      if (existing != null) {
        // Keep what the user entered before and the learned BLE address.
        profile.passphrase = existing.passphrase;
        profile.bleRemoteId = existing.bleRemoteId;
        profile.lastTransport = existing.lastTransport;
        profile.name = existing.name;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => DeviceFormScreen(existing: profile, fromQr: true)),
      );
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      appBar: AppBar(title: Text(l.scanQr), actions: [
        IconButton(icon: const Icon(Icons.flashlight_on_outlined), onPressed: _controller.toggleTorch),
      ]),
      body: Stack(children: [
        MobileScanner(controller: _controller, onDetect: _onDetect),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: Colors.black54,
            padding: const EdgeInsets.all(16),
            child: Text(l.scanHint, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
          ),
        ),
      ]),
    );
  }
}
