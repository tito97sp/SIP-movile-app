import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_models.dart';
import '../../core/storage/config_store.dart';
import '../../core/transport/transport.dart';
import '../../state/controller_session.dart';
import '../screens/options_screen.dart';
import '../screens/stations_screen.dart';
import '../util.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final p = s.profile;
    final theme = Theme.of(context);
    Widget header(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
      child: Text(t, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
    // One rounded card per section, rows separated by inset dividers.
    Widget group(List<Widget> rows) => Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(indent: 56), rows[i]],
        ],
      ),
    );
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(value: s, child: screen),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      children: [
        header(l.controllerSection),
        group([
          ListTile(
            leading: const Icon(Icons.tune),
            title: Text(l.controllerSection),
            subtitle: Text(s.config?.deviceName ?? p.name),
            trailing: const Icon(Icons.chevron_right),
            enabled: s.hasBridge,
            onTap: () => open(const OptionsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.water_drop_outlined),
            title: Text(l.stationsSection),
            subtitle: Text('${s.stationCount}'),
            trailing: const Icon(Icons.chevron_right),
            enabled: s.hasBridge,
            onTap: () => open(const StationsScreen()),
          ),
        ]),
        header(l.backupSection),
        group([
          FutureBuilder<ConfigSnapshot?>(
            future: s.configs.load(p.key),
            builder: (c, snap) {
              final at = (snap.data?.raw['cached_at'] as String?)?.replaceFirst('T', ' ').split('.').first;
              return ListTile(
                leading: const Icon(Icons.phone_android),
                title: Text(at == null ? l.noBackup : l.lastBackup(at)),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: Text(l.exportConfig),
            enabled: s.config != null,
            onTap: () async {
              final f = await s.configs.exportFile(s.config!);
              if (context.mounted) await shareFile(context, f);
            },
          ),
          ListTile(
            leading: const Icon(Icons.file_open_outlined),
            title: Text(l.applyConfig),
            enabled: s.hasBridge,
            onTap: () => _applyFile(context, s),
          ),
        ]),
        header(l.securitySection),
        group([
          ListTile(
            leading: const Icon(Icons.password),
            title: Text(l.changePassphrase),
            onTap: () => _changePassphrase(context, s),
          ),
        ]),
        header(l.connectionSection),
        group([
          ListTile(
            leading: Icon(s.kind == TransportKind.wifi ? Icons.wifi : Icons.bluetooth),
            title: Text(s.kind == TransportKind.wifi ? '${p.ssid} · ${p.ip}:${p.port}' : p.bleName),
            subtitle: Text('${l.firmware}: ${s.options?.firmware ?? '-'}'),
          ),
        ]),
        const SizedBox(height: 24),
      ],
    );
  }

  Future<void> _applyFile(BuildContext context, ControllerSession s) async {
    final l = context.l;
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || !context.mounted) return;
    final cfg = ConfigStore.parse(await files.first.xFile.readAsString());
    if (!context.mounted) return;
    if (cfg == null) {
      toast(context, l.invalidConfigFile);
      return;
    }
    var msg = l.applyConfigQ(s.profile.name);
    if (cfg.deviceId.isNotEmpty && cfg.deviceId != s.bridge?.id) {
      msg = '${l.otherController(cfg.deviceName)}\n\n$msg';
    }
    if (!await confirm(context, msg, action: l.applyConfig.replaceAll('…', ''), danger: true)) return;
    if (!context.mounted) return;
    await guarded(
      context,
      () => s.run((api) async {
        final doc = cfg.importDocument();
        await api.importConfig(doc, dryRun: true); // validate everything first
        await api.importConfig(doc);
      }, full: true),
      success: l.configApplied,
    );
  }

  Future<void> _changePassphrase(BuildContext context, ControllerSession s) async {
    final l = context.l;
    final cur = TextEditingController(text: s.profile.passphrase);
    final next = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.changePassphrase),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cur,
              obscureText: true,
              decoration: InputDecoration(labelText: l.currentPassphrase),
            ),
            TextField(
              controller: next,
              obscureText: true,
              decoration: InputDecoration(labelText: l.newPassphrase),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.save)),
        ],
      ),
    );
    if (ok != true || next.text.isEmpty || !context.mounted) return;
    final done = await guarded(context, () => s.api.changePassphrase(cur.text, next.text), success: l.saved);
    if (done) {
      s.profile.passphrase = next.text;
      await s.devices.upsert(s.profile);
    }
  }
}
