import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/device_profile.dart';
import '../../core/transport/transport.dart';
import '../../state/devices_model.dart';
import '../util.dart';
import 'controller_screen.dart';
import 'device_form_screen.dart';
import 'qr_scan_screen.dart';
import '../widgets/app_menu.dart';
import '../widgets/update_banner.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final model = context.watch<DevicesModel>();
    final devices = model.devices;
    return WhatsNewGate(
        child: Scaffold(
      appBar: AppBar(title: Text(l.controllers), actions: const [AppMenu()]),
      body: !model.loaded
          ? const Center(child: CircularProgressIndicator())
          : devices.isEmpty
              ? _Empty(onAdd: () => _add(context))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                  children: [
                    const UpdateBanner(),
                    for (final d in devices) _DeviceCard(device: d),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => Navigator.push(context, ControllerScreen.demoRoute(l.demoController)),
                        icon: const Icon(Icons.science_outlined),
                        label: Text(l.tryDemo),
                      ),
                    ),
                  ],
                ),
      floatingActionButton: devices.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: Text(l.addController),
            ),
    ));
  }

  static Future<void> _add(BuildContext context) async {
    final l = context.l;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.qr_code_scanner),
            title: Text(l.scanQr),
            onTap: () => Navigator.pop(c, 'qr'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(l.enterManually),
            onTap: () => Navigator.pop(c, 'manual'),
          ),
        ]),
      ),
    );
    if (!context.mounted || choice == null) return;
    if (choice == 'qr') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScanScreen()));
    } else {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const DeviceFormScreen()));
    }
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.water_drop_outlined, size: 72, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(l.noControllers, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(l.addController),
            style: FilledButton.styleFrom(minimumSize: const Size(220, 56)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context, ControllerScreen.demoRoute(l.demoController)),
            icon: const Icon(Icons.science_outlined),
            label: Text(l.tryDemo),
            style: OutlinedButton.styleFrom(minimumSize: const Size(220, 48)),
          ),
          const SizedBox(height: 24),
          const UpdateBanner(),
        ]),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device});
  final DeviceProfile device;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final last = device.lastTransport;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 4, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.primary, Color.lerp(c.primary, Colors.black, .25)!],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.water_drop_rounded, color: c.onPrimary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(device.name, style: theme.textTheme.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (last != null)
                  Text(l.lastUsedVia(last == TransportKind.wifi ? l.wifi : l.bluetooth),
                      style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant)),
              ]),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => DeviceFormScreen(existing: device)));
                } else if (v == 'delete' &&
                    await confirm(context, l.deleteControllerQ(device.name), action: l.delete, danger: true) &&
                    context.mounted) {
                  await context.read<DevicesModel>().remove(device);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(l.edit)),
                PopupMenuItem(value: 'delete', child: Text(l.delete)),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          // The user explicitly picks the link (field requirement).
          Row(children: [
            Expanded(
              child: _LinkButton(
                icon: Icons.wifi,
                label: l.wifi,
                hint: device.hasWifi ? (device.ssid.isEmpty ? device.ip : device.ssid) : l.wifiNotConfigured,
                enabled: device.hasWifi,
                highlighted: last == TransportKind.wifi,
                onTap: () => _open(context, TransportKind.wifi),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _LinkButton(
                icon: Icons.bluetooth,
                label: l.bluetooth,
                hint: device.hasBle ? device.bleName : l.bleNotConfigured,
                enabled: device.hasBle,
                highlighted: last == TransportKind.ble,
                onTap: () => _open(context, TransportKind.ble),
              ),
            ),
            const SizedBox(width: 12),
          ]),
        ]),
      ),
    );
  }

  void _open(BuildContext context, TransportKind kind) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ControllerScreen(profile: device, kind: kind)),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.hint,
    required this.enabled,
    required this.highlighted,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String hint;
  final bool enabled;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final child = Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 22),
      const SizedBox(width: 10),
      Flexible(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label),
          Text(hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400)),
        ]),
      ),
    ]);
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(60)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    );
    return highlighted
        ? FilledButton(style: style, onPressed: enabled ? onTap : null, child: child)
        : FilledButton.tonal(style: style, onPressed: enabled ? onTap : null, child: child);
  }
}
