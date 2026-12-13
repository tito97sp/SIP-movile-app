import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/controller_session.dart';
import '../util.dart';

/// Edits SIP options through the bridge's partial config import, so only the
/// changed keys are sent (SIP's own /co form resets unspecified flags).
class OptionsScreen extends StatefulWidget {
  const OptionsScreen({super.key});

  @override
  State<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends State<OptionsScreen> {
  late final Map<String, dynamic> _orig;
  late final Map<String, dynamic> o;

  @override
  void initState() {
    super.initState();
    _orig = Map.of(context.read<ControllerSession>().config?.options ?? {});
    o = Map.of(_orig);
  }

  int _i(String k, [int d = 0]) => (o[k] as num?)?.toInt() ?? d;
  bool _b(String k) => _i(k) != 0;

  Future<void> _save() async {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final changed = {for (final e in o.entries) if (_orig[e.key] != e.value) e.key: e.value};
    if (changed.isEmpty) {
      Navigator.pop(context);
      return;
    }
    // Turning the passphrase on: the app must know it or it locks itself out.
    if (changed['upas'] == 1 && s.profile.passphrase.isEmpty) {
      final c = TextEditingController();
      final pw = await showDialog<String>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text(l.enterPassphrase),
          content: TextField(controller: c, obscureText: true, autofocus: true),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(d, c.text), child: Text(l.ok)),
          ],
        ),
      );
      if (pw == null || pw.isEmpty || !mounted) return;
      s.profile.passphrase = pw;
      await s.devices.upsert(s.profile);
    }
    if (!mounted) return;
    final ok = await guarded(context, () => s.run((api) async {
          await api.importConfig({'format': 'sip-config', 'version': 1, 'options': changed});
          api.passphrase = s.profile.passphrase;
        }, full: true), success: l.saved);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    Widget sw(String key, String title, {String? subtitle}) => SwitchListTile(
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          value: _b(key),
          onChanged: (v) => setState(() => o[key] = v ? 1 : 0),
        );
    Widget num(String key, String title, {int min = 0, int max = 9999}) => ListTile(
          title: Text(title),
          trailing: Text('${_i(key)}', style: Theme.of(context).textTheme.titleMedium),
          onTap: () async {
            final v = await askNumber(context, title, initial: _i(key), min: min, max: max);
            if (v != null) setState(() => o[key] = v);
          },
        );
    Widget text(String key, String title) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextFormField(
            initialValue: '${o[key] ?? ''}',
            decoration: InputDecoration(labelText: title, border: const OutlineInputBorder()),
            onChanged: (v) => o[key] = v,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.controllerSection)),
      body: ListView(children: [
        text('name', l.name),
        text('loc', l.location),
        ListTile(
          title: Text('${l.waterLevel}: ${_i('wl', 100)}%'),
          subtitle: Slider(
            value: _i('wl', 100).clamp(0, 250).toDouble(),
            max: 250,
            divisions: 50,
            label: '${_i('wl', 100)}%',
            onChanged: (v) => setState(() => o['wl'] = v.round()),
          ),
        ),
        sw('seq', l.sequential, subtitle: l.sequentialHint),
        num('sdt', l.stationDelay, max: 3600),
        ListTile(
          title: Text(l.masterStation),
          trailing: DropdownButton<int>(
            value: _i('mas').clamp(0, s.stationCount),
            items: [
              DropdownMenuItem(value: 0, child: Text(l.none)),
              for (var i = 1; i <= s.stationCount; i++)
                DropdownMenuItem(value: i, child: Text('$i. ${s.stationInfo?.nameOf(i - 1) ?? ''}')),
            ],
            onChanged: (v) => setState(() => o['mas'] = v ?? 0),
          ),
        ),
        if (_i('mas') > 0) ...[
          num('mton', l.masterOnDelay, min: -60, max: 60),
          num('mtoff', l.masterOffDelay, min: -60, max: 60),
        ],
        sw('urs', l.useRainSensor),
        if (_b('urs')) sw('rst', l.rainSensorNO),
        sw('idd', l.individualDurations),
        sw('lg', l.logging),
        num('nbrd', l.expansionBoards, min: 1, max: 64),
        sw('upas', l.requirePassphrase),
        const SizedBox(height: 80),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: s.busy ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l.save),
          ),
        ),
      ),
    );
  }
}
