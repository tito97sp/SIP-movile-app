import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/device_profile.dart';
import '../../state/devices_model.dart';
import '../util.dart';

/// Add (manual), confirm (after QR scan) or edit a controller.
class DeviceFormScreen extends StatefulWidget {
  const DeviceFormScreen({super.key, this.existing, this.fromQr = false});

  final DeviceProfile? existing;
  final bool fromQr;

  @override
  State<DeviceFormScreen> createState() => _DeviceFormScreenState();
}

class _DeviceFormScreenState extends State<DeviceFormScreen> {
  final _form = GlobalKey<FormState>();
  late final DeviceProfile p = widget.existing ??
      DeviceProfile(key: DevicesModel.newKey(), name: 'SIP', ip: '10.42.0.1');
  late final _name = TextEditingController(text: p.name);
  late final _ble = TextEditingController(text: p.bleName);
  late final _pin = TextEditingController(text: p.pin);
  late final _ssid = TextEditingController(text: p.ssid);
  late final _psk = TextEditingController(text: p.wifiPassword);
  late final _ip = TextEditingController(text: p.ip);
  late final _port = TextEditingController(text: '${p.port}');
  late final _pw = TextEditingController(text: p.passphrase);
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    _showAdvanced = !widget.fromQr;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    p
      ..name = _name.text.trim()
      ..bleName = _ble.text.trim()
      ..pin = _pin.text.trim()
      ..ssid = _ssid.text.trim()
      ..wifiPassword = _psk.text
      ..ip = _ip.text.trim()
      ..port = int.tryParse(_port.text.trim()) ?? 80
      ..passphrase = _pw.text;
    await context.read<DevicesModel>().upsert(p);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget field(TextEditingController c, String label,
            {String? hint, bool secret = false, TextInputType? type, String? Function(String?)? validator}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: c,
            obscureText: secret,
            keyboardType: type,
            validator: validator,
            decoration: InputDecoration(labelText: label, helperText: hint, border: const OutlineInputBorder()),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? l.addController : p.name)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          field(_name, l.name, validator: (v) => (v ?? '').trim().isEmpty ? l.required : null),
          field(_pw, l.passphrase, hint: l.passphraseHint, secret: true),
          if (widget.fromQr)
            TextButton.icon(
              onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
              icon: Icon(_showAdvanced ? Icons.expand_less : Icons.expand_more),
              label: Text(l.connectionSection),
            ),
          if (_showAdvanced) ...[
            const SizedBox(height: 8),
            Text(l.bluetooth, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            field(_ble, l.bluetoothName, hint: 'SIP-xxxxxx'),
            field(_pin, l.pairingPin, type: TextInputType.number),
            Text(l.wifi, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            field(_ssid, l.hotspotSsid),
            field(_psk, l.hotspotPassword, secret: true),
            field(_ip, l.ipAddress, type: TextInputType.url),
            field(_port, l.port, type: TextInputType.number),
          ],
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l.save),
          ),
        ),
      ),
    );
  }
}
