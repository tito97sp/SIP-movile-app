import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/program.dart';
import '../../state/controller_session.dart';
import '../util.dart';

/// Create / edit a program. Mirrors the options of SIP's own program editor.
class ProgramEditorScreen extends StatefulWidget {
  const ProgramEditorScreen({super.key, required this.index, required this.program});

  /// -1 for a new program.
  final int index;
  final Program program;

  @override
  State<ProgramEditorScreen> createState() => _ProgramEditorScreenState();
}

class _ProgramEditorScreenState extends State<ProgramEditorScreen> {
  late final Program p = widget.program;
  late final _name = TextEditingController(text: p.name);
  late bool _repeat = p.cycleMin > 0;
  late int _startsIn;

  @override
  void initState() {
    super.initState();
    final dse = context.read<ControllerSession>().settings?.daysSinceEpoch ?? 0;
    _startsIn = p.isInterval ? p.startsInDays(dse) : 0;
  }

  Future<void> _pickTime(int current, ValueChanged<int> set) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (current ~/ 60) % 24, minute: current % 60),
    );
    if (t != null) setState(() => set(t.hour * 60 + t.minute));
  }

  Future<void> _save() async {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final dse = s.settings?.daysSinceEpoch ?? 0;
    p.name = _name.text.trim();
    if (p.isInterval) p.setStartsIn(_startsIn, dse);
    if (!_repeat) {
      p.cycleMin = 0;
      p.stopMin = p.startMin + (p.runMinutes(s.stationCount).clamp(1, 1440));
    }
    final errs = p.validate(nst: s.stationCount);
    if (errs.isNotEmpty) {
      final msg = switch (errs.first) {
        'endBeforeStart' => l.errEndBeforeStart,
        'noStations' => l.errNoStations,
        'badInterval' => l.errBadInterval,
        'noDays' => l.errNoDays,
        _ => l.errNoDuration,
      };
      toast(context, msg);
      return;
    }
    final ok = await guarded(
        context, () => s.run((api) => api.saveProgram(widget.index, p, daysSinceEpoch: dse), full: true),
        success: l.saved);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final days = l.daysShort.split(',');
    final idd = p.durations.length > 1;
    final theme = Theme.of(context);
    Widget section(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Text(t, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(widget.index < 0 ? l.newProgram : l.edit)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: l.name, border: const OutlineInputBorder()),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.enabled),
          value: p.enabled,
          onChanged: (v) => setState(() => p.enabled = v),
        ),
        section(l.schedule),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(l.weekly)),
            ButtonSegment(value: true, label: Text(l.interval)),
          ],
          selected: {p.isInterval},
          onSelectionChanged: (v) => setState(() {
            if (v.first) {
              p.type = 'interval';
              if (p.intervalDays < 1) p.intervalDays = 2;
              _startsIn = 0;
            } else {
              p.type = 'alldays';
              p.intervalDays = 0;
              p.dayMask = 127;
            }
          }),
        ),
        const SizedBox(height: 12),
        if (!p.isInterval) ...[
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < 7; i++)
              FilterChip(
                label: Text(days[i]),
                selected: p.weekday(i),
                onSelected: (v) => setState(() => p.setWeekday(i, v)),
              ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: p.type,
            decoration: InputDecoration(labelText: l.restriction, border: const OutlineInputBorder()),
            items: [
              DropdownMenuItem(value: 'alldays', child: Text(l.noRestriction)),
              DropdownMenuItem(value: 'evendays', child: Text(l.evenDays)),
              DropdownMenuItem(value: 'odddays', child: Text(l.oddDays)),
            ],
            onChanged: (v) => setState(() => p.type = v ?? 'alldays'),
          ),
        ] else
          Row(children: [
            Expanded(
              child: _NumberField(
                label: l.intervalDays,
                value: p.intervalDays,
                min: 1,
                max: 365,
                onChanged: (v) => setState(() {
                  p.intervalDays = v;
                  if (_startsIn >= v) _startsIn = v - 1;
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _NumberField(
                key: ValueKey('startsIn${p.intervalDays}'),
                label: l.startsIn,
                value: _startsIn,
                min: 0,
                max: p.intervalDays - 1,
                onChanged: (v) => setState(() => _startsIn = v),
              ),
            ),
          ]),
        section(l.startTime),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule),
          title: Text(hhmm(p.startMin), style: theme.textTheme.headlineSmall),
          onTap: () => _pickTime(p.startMin, (v) => p.startMin = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.repeat),
          value: _repeat,
          onChanged: (v) => setState(() {
            _repeat = v;
            if (v) {
              if (p.cycleMin <= 0) p.cycleMin = 120;
              if (p.stopMin <= p.startMin + 1) p.stopMin = (p.startMin + 12 * 60).clamp(0, 1439);
            }
          }),
        ),
        if (_repeat)
          Row(children: [
            Expanded(
              child: _NumberField(
                label: l.repeatEvery,
                value: p.cycleMin,
                min: 1,
                max: 1440,
                onChanged: (v) => p.cycleMin = v,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                icon: const Icon(Icons.schedule),
                label: Text('${l.endTime}: ${hhmm(p.stopMin)}'),
                onPressed: () => _pickTime(p.stopMin, (v) => p.stopMin = v),
              ),
            ),
          ]),
        section(l.stations),
        if (!idd)
          _NumberField(
            label: l.durationEach,
            value: p.durationFor(0) ~/ 60,
            min: 0,
            max: 1440,
            onChanged: (v) => p.durations = [v * 60],
          ),
        for (var sid = 0; sid < s.stationCount; sid++)
          if (sid + 1 != (s.options?.master ?? 0))
            Row(children: [
              Expanded(
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text('${sid + 1}. ${s.stationInfo?.nameOf(sid) ?? 'S${sid + 1}'}'),
                  value: p.stationSelected(sid),
                  onChanged: (v) => setState(() => p.setStation(sid, v ?? false)),
                ),
              ),
              if (idd && p.stationSelected(sid))
                SizedBox(
                  width: 110,
                  child: _NumberField(
                    label: 'min',
                    value: p.durationFor(sid) ~/ 60,
                    min: 0,
                    max: 1440,
                    onChanged: (v) {
                      final d = p.durations;
                      while (d.length <= sid) {
                        d.add(0);
                      }
                      d[sid] = v * 60;
                      p.durations = d;
                    },
                  ),
                ),
            ]),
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

class _NumberField extends StatefulWidget {
  const _NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 9999,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final _c = TextEditingController(text: '${widget.value}');

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: widget.label, border: const OutlineInputBorder()),
        onChanged: (t) {
          final v = int.tryParse(t.trim());
          if (v != null && v >= widget.min && v <= widget.max) widget.onChanged(v);
        },
      );
}
