import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/controller_session.dart';
import '../util.dart';

/// Water selected stations once, right now (SIP "Run once").
class RunOnceTab extends StatefulWidget {
  const RunOnceTab({super.key});

  @override
  State<RunOnceTab> createState() => _RunOnceTabState();
}

class _RunOnceTabState extends State<RunOnceTab> {
  final Map<int, int> _minutes = {};

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final master = s.options?.master ?? 0;
    final stations = [
      for (var sid = 0; sid < s.stationCount; sid++)
        if (sid + 1 != master && !(s.stationInfo != null && _isDisabled(s, sid))) sid,
    ];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(l.runOnceHint),
      ),
      Expanded(
        child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final sid in stations)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                title: Text('${sid + 1}. ${s.stationInfo?.nameOf(sid) ?? ''}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: (_minutes[sid] ?? 0) == 0
                        ? null
                        : () => setState(() => _minutes[sid] = (_minutes[sid]! - 5).clamp(0, 1440)),
                  ),
                  InkWell(
                    onTap: () async {
                      final v = await askNumber(context, l.minutesLabel, initial: _minutes[sid] ?? 0, max: 1440);
                      if (v != null) setState(() => _minutes[sid] = v);
                    },
                    child: SizedBox(
                      width: 56,
                      child: Text('${_minutes[sid] ?? 0} min',
                          textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setState(() => _minutes[sid] = ((_minutes[sid] ?? 0) + 5).clamp(0, 1440)),
                  ),
                ]),
              ),
            ),
        ]),
      ),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.play_arrow),
            label: Text(l.runOnceStart),
            onPressed: s.busy ? null : () => _start(s),
          ),
        ),
      ),
    ]);
  }

  bool _isDisabled(ControllerSession s, int sid) {
    final mask = s.stationInfo!.disabled;
    final b = sid ~/ 8;
    return b < mask.length && mask[b] & (1 << (sid % 8)) != 0;
  }

  Future<void> _start(ControllerSession s) async {
    final l = context.l;
    final durations = List<int>.generate(s.stationCount, (sid) => (_minutes[sid] ?? 0) * 60);
    if (durations.every((d) => d == 0)) {
      toast(context, l.runOnceEmpty);
      return;
    }
    if (s.settings?.enabled == false) {
      toast(context, l.systemOffWarn);
      return;
    }
    final ok = await guarded(context, () => s.run((api) => api.runOnce(durations)), success: l.runOnceStarted);
    if (ok) setState(_minutes.clear);
  }
}
