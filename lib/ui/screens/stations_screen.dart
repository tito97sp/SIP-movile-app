import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/controller_session.dart';
import '../util.dart';

/// Station names and flags, saved via the bridge's partial config import.
class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  late List<String> names;
  late List<int> show, ir, mo;
  late int maxLen;

  @override
  void initState() {
    super.initState();
    final s = context.read<ControllerSession>();
    final st = s.config?.stations ?? {};
    List<int> ints(Object? v, int fill) =>
        [for (var b = 0; b < s.boards; b++) (v is List && b < v.length) ? (v[b] as num).toInt() : fill];
    names = [for (var i = 0; i < s.stationCount; i++) s.stationInfo?.nameOf(i) ?? 'S${i + 1}'];
    show = ints(st['show'], 255);
    ir = ints(st['ir'], 0);
    mo = ints(st['mo'], 0);
    maxLen = s.stationInfo?.maxNameLength ?? 32;
  }

  bool _bit(List<int> m, int sid) => m[sid ~/ 8] & (1 << (sid % 8)) != 0;
  void _set(List<int> m, int sid, bool on) => setState(() {
        final b = sid ~/ 8, bit = 1 << (sid % 8);
        m[b] = on ? m[b] | bit : m[b] & ~bit;
      });

  Future<void> _save() async {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final ok = await guarded(
        context,
        () => s.run(
            (api) => api.importConfig({
                  'format': 'sip-config',
                  'version': 1,
                  'stations': {'names': names, 'show': show, 'ir': ir, 'mo': mo},
                }),
            full: true),
        success: l.saved);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final master = s.options?.master ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(l.stationsSection)),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: names.length,
        itemBuilder: (c, sid) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              TextFormField(
                initialValue: names[sid],
                maxLength: maxLen,
                decoration: InputDecoration(
                  labelText: '${l.name} ${sid + 1}${sid + 1 == master ? ' (${l.master})' : ''}',
                  counterText: '',
                ),
                onChanged: (v) => names[sid] = v,
              ),
              Wrap(spacing: 8, children: [
                FilterChip(
                  label: Text(l.enabled),
                  selected: _bit(show, sid),
                  onSelected: (v) => _set(show, sid, v),
                ),
                FilterChip(
                  label: Text(l.ignoreRain),
                  selected: _bit(ir, sid),
                  onSelected: (v) => _set(ir, sid, v),
                ),
                if (master > 0 && sid + 1 != master)
                  FilterChip(
                    label: Text(l.usesMaster),
                    selected: _bit(mo, sid),
                    onSelected: (v) => _set(mo, sid, v),
                  ),
              ]),
            ]),
          ),
        ),
      ),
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
