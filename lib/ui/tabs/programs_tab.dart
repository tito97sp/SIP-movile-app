import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/program.dart';
import '../../l10n/app_localizations.dart';
import '../../state/controller_session.dart';
import '../screens/program_editor_screen.dart';
import '../util.dart';

String programTitle(AppLocalizations l, Program p, int index) =>
    p.name.trim().isEmpty ? l.programUnnamed('${index + 1}') : p.name;

String programSummary(AppLocalizations l, Program p, int dse) {
  final days = l.daysShort.split(',');
  final String when;
  if (p.isInterval) {
    when = '${l.everyNDays('${p.intervalDays}')} (${l.startsIn}: ${p.startsInDays(dse)})';
  } else {
    final sel = [
      for (var i = 0; i < 7; i++)
        if (p.weekday(i)) days[i],
    ].join(' ');
    final restr = switch (p.type) {
      'evendays' => ' · ${l.evenDays}',
      'odddays' => ' · ${l.oddDays}',
      _ => '',
    };
    when = '$sel$restr';
  }
  final time = p.cycleMin == 0
      ? l.summaryAt(hhmm(p.startMin))
      : l.summaryRepeat(hhmm(p.startMin), hhmm(p.stopMin), '${p.cycleMin}');
  return '$when\n$time';
}

class ProgramsTab extends StatelessWidget {
  const ProgramsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final dse = s.settings?.daysSinceEpoch ?? 0;
    return Scaffold(
      body: s.programs.isEmpty
          ? Center(child: Text(l.noPrograms))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              itemCount: s.programs.length,
              itemBuilder: (c, i) {
                final p = s.programs[i];
                final title = programTitle(l, p, i);
                final theme = Theme.of(c);
                final cs = theme.colorScheme;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: p.enabled ? null : cs.surfaceContainerLowest,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 12, 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: p.enabled ? cs.primaryContainer : cs.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                hhmm(p.startMin),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: p.enabled ? cs.onPrimaryContainer : cs.onSurfaceVariant,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Opacity(
                                opacity: p.enabled ? 1 : .6,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(title, style: theme.textTheme.titleMedium),
                                    const SizedBox(height: 2),
                                    Text(
                                      programSummary(l, p, dse),
                                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Switch(
                              value: p.enabled,
                              onChanged: s.busy
                                  ? null
                                  : (v) => guarded(c, () => s.run((api) => api.enableProgram(i, v), full: true)),
                            ),
                          ],
                        ),
                      ),
                      OverflowBar(
                        alignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: Text(l.runNow),
                            onPressed: () async {
                              if (await confirm(c, l.runNowQ(title), action: l.runNow) && c.mounted) {
                                await guarded(c, () => s.run((api) => api.runProgram(i)));
                              }
                            },
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.edit),
                            label: Text(l.edit),
                            onPressed: () => _edit(c, s, i, p.copy()),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: l.delete,
                            onPressed: () async {
                              if (await confirm(c, l.deleteProgramQ(title), action: l.delete, danger: true) &&
                                  c.mounted) {
                                await guarded(c, () => s.run((api) => api.deleteProgram(i), full: true));
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newProgram',
        onPressed: () =>
            _edit(context, s, -1, Program.blank(nbrd: s.boards, individualDurations: s.individualDurations)),
        icon: const Icon(Icons.add),
        label: Text(l.newProgram),
      ),
    );
  }

  void _edit(BuildContext context, ControllerSession s, int index, Program p) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: s,
          child: ProgramEditorScreen(index: index, program: p),
        ),
      ),
    );
  }
}
