import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_event.dart';
import '../../core/update/changelog.dart';
import '../../state/controller_session.dart';
import '../../state/firmware_model.dart';
import '../theme.dart';
import '../util.dart';
import 'changelog_sheet.dart';

String _when(DateTime utc) {
  final t = utc.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}';
}

/// Icon, colours and texts for one journal entry.
({IconData icon, Color tint, String title, String body}) describeEvent(BuildContext context, ControllerEvent e) {
  final l = context.l;
  final p = SipColors.of(context);
  switch (e.type) {
    case 'power_outage':
      final from = e.dataTime('from'), to = e.dataTime('to');
      return (
        icon: Icons.power_off_rounded,
        tint: p.danger,
        title: l.evPowerOutage,
        body: from == null || to == null
            ? ''
            : l.evPowerOutageBody(_when(from), _when(to), shortDuration(to.difference(from))),
      );
    case 'clock_lost':
      return (icon: Icons.history_toggle_off_rounded, tint: p.danger, title: l.evClockLost, body: l.evClockLostBody);
    case 'updated':
      return (
        icon: Icons.system_update_alt_rounded,
        tint: p.accent,
        title: l.evUpdated('${e.data['to'] ?? ''}'),
        body: l.evUpdatedBody('${e.data['from'] ?? ''}'),
      );
    case 'rain_started':
      return (icon: Icons.umbrella_rounded, tint: p.onWatering, title: l.evRainStarted, body: l.evRainStartedBody);
    case 'rain_stopped':
      return (icon: Icons.wb_sunny_outlined, tint: p.onWaiting, title: l.evRainStopped, body: l.evRainStoppedBody);
    case 'clock_set':
      final before = e.dataTime('before'), after = e.dataTime('after');
      return (
        icon: Icons.schedule_rounded,
        tint: p.onWaiting,
        title: l.evClockSet,
        body: before == null || after == null ? '' : l.evClockSetBody(driftText(after.difference(before))),
      );
    default:
      return (icon: Icons.info_outline_rounded, tint: p.ink2, title: l.evUnknown(e.type), body: '');
  }
}

class EventRow extends StatelessWidget {
  const EventRow({super.key, required this.event});
  final ControllerEvent event;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    final d = describeEvent(context, event);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconBadge(icon: d.icon, bg: d.tint.withValues(alpha: .13), fg: d.tint, size: 38),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(d.title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: p.ink)),
              ),
              const SizedBox(width: 8),
              Text(_when(event.time), style: TextStyle(fontSize: 12.5, color: p.ink2)),
            ]),
            if (d.body.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(d.body, style: TextStyle(fontSize: 13.5, color: p.ink2, height: 1.3)),
            ],
            if (event.type == 'updated')
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                onPressed: () => _showUpdateChanges(context, event),
                child: Text(context.l.seeChanges),
              ),
          ]),
        ),
      ]),
    );
  }
}

void _showUpdateChanges(BuildContext context, ControllerEvent e) {
  final s = context.read<ControllerSession>();
  final fw = Provider.of<FirmwareModel?>(context, listen: false);
  showChangelog(context,
      title: context.l.whatsNewPi,
      log: s.changelog('${e.data['from'] ?? ''}', '${e.data['to'] ?? ''}', fallback: fw?.changelog ?? Changelog.empty));
}

/// Status tab: what happened since this phone last looked.
class EventsCard extends StatelessWidget {
  const EventsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final p = SipColors.of(context);
    final evs = s.newEvents;
    if (evs.isEmpty) return const SizedBox.shrink();
    final alert = evs.any((e) => e.level == EventLevel.alert);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: alert ? Border.all(color: p.danger.withValues(alpha: .35), width: 1.2) : null,
        boxShadow: p.softShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(
              child: Text(l.eventsHeader,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: .6, color: p.ink2)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: alert ? p.danger : p.accent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text('${evs.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        for (final e in evs.take(3)) EventRow(event: e),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => EventsScreen.open(context, s), child: Text(l.eventsAll)),
            const SizedBox(width: 4),
            FilledButton(onPressed: s.markEventsSeen, child: Text(l.eventsSeen)),
            const SizedBox(width: 8),
          ]),
        ),
      ]),
    );
  }
}

/// The controller's whole journal, newest first.
class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  static Future<void> open(BuildContext context, ControllerSession s) => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ChangeNotifierProvider.value(value: s, child: const EventsScreen()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final p = SipColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.eventsTitle)),
      body: FutureBuilder<List<ControllerEvent>>(
        future: s.allEvents().whenComplete(s.markEventsSeen),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text(errorText(l, snap.error)));
          final evs = snap.data;
          if (evs == null) return const Center(child: CircularProgressIndicator());
          if (evs.isEmpty) return Center(child: Text(l.eventsEmpty, style: TextStyle(color: p.ink2)));
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            GroupCard(indent: 68, children: [for (final e in evs) EventRow(event: e)]),
          ]);
        },
      ),
    );
  }
}
