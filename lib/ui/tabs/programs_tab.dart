import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/program.dart';
import '../../l10n/app_localizations.dart';
import '../../state/controller_session.dart';
import '../screens/program_editor_screen.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/watering_calendar.dart';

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

class ProgramsTab extends StatefulWidget {
  const ProgramsTab({super.key});

  @override
  State<ProgramsTab> createState() => _ProgramsTabState();
}

class _ProgramsTabState extends State<ProgramsTab> {
  bool _calendar = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final dse = s.settings?.daysSinceEpoch ?? 0;
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, icon: const Icon(Icons.view_agenda_outlined), label: Text(l.viewList)),
                  ButtonSegment(value: true, icon: const Icon(Icons.view_timeline_outlined), label: Text(l.viewCalendar)),
                ],
                selected: {_calendar},
                onSelectionChanged: (v) => setState(() => _calendar = v.single),
              ),
            ),
          ),
          Expanded(child: _calendar ? const WateringCalendar() : _list(l, s, dse)),
        ],
      ),
      floatingActionButton: _calendar ? null : FloatingActionButton.extended(
        heroTag: 'newProgram',
        onPressed: () =>
            _edit(context, s, -1, Program.blank(nbrd: s.boards, individualDurations: s.individualDurations)),
        icon: const Icon(Icons.add),
        label: Text(l.newProgram),
      ),
    );
  }

  Widget _list(AppLocalizations l, ControllerSession s, int dse) => s.programs.isEmpty
      ? Center(child: Text(l.noPrograms))
      : ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          itemCount: s.programs.length,
          itemBuilder: (c, i) {
            final p = s.programs[i];
            final title = programTitle(l, p, i);
            final theme = Theme.of(c);
            final cs = theme.colorScheme;
            final sc = SipColors.of(c);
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        _PillAction(
                          icon: Icons.play_arrow_rounded,
                          label: l.runNow,
                          bg: sc.accentSoft,
                          fg: sc.accent,
                          onTap: () async {
                            if (await confirm(c, l.runNowQ(title), action: l.runNow) && c.mounted) {
                              await guarded(c, () => s.run((api) => api.runProgram(i)));
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        _PillAction(
                          icon: Icons.edit_rounded,
                          label: l.edit,
                          bg: sc.cardAlt,
                          fg: sc.ink,
                          onTap: () => _edit(c, s, i, p.copy()),
                        ),
                        const Spacer(),
                        _PillAction(
                          icon: Icons.delete_outline_rounded,
                          tooltip: l.delete,
                          bg: sc.dangerSoft,
                          fg: sc.danger,
                          onTap: () async {
                            if (await confirm(c, l.deleteProgramQ(title), action: l.delete, danger: true) &&
                                c.mounted) {
                              await guarded(c, () => s.run((api) => api.deleteProgram(i), full: true));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );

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

/// Compact pill button used on program cards (icon only when [label] is null).
class _PillAction extends StatelessWidget {
  const _PillAction({
    required this.icon,
    this.label,
    this.tooltip,
    required this.bg,
    required this.fg,
    required this.onTap,
  });
  final IconData icon;
  final String? label;
  final String? tooltip;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: bg,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: label == null ? 10 : 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: fg),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip!, child: child);
  }
}
