import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_models.dart';
import '../../state/controller_session.dart';
import '../util.dart';

class LogTab extends StatefulWidget {
  const LogTab({super.key});

  @override
  State<LogTab> createState() => _LogTabState();
}

class _LogTabState extends State<LogTab> {
  DateTime? _day;
  Future<List<LogEntry>>? _future;

  DateTime _today(ControllerSession s) {
    final d = s.settings?.deviceDateTime ?? DateTime.now();
    return DateTime(d.year, d.month, d.day);
  }

  void _load(ControllerSession s, DateTime day) {
    setState(() {
      _day = day;
      _future = s.api.log(day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final day = _day ?? _today(s);
    _future ??= s.api.log(day);
    String two(int v) => v.toString().padLeft(2, '0');
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _load(s, day.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: TextButton.icon(
              icon: const Icon(Icons.calendar_today),
              label: Text('${day.year}-${two(day.month)}-${two(day.day)}'),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: day,
                  firstDate: DateTime(2015),
                  lastDate: _today(s),
                );
                if (d != null) _load(s, d);
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: day.isBefore(_today(s)) ? () => _load(s, day.add(const Duration(days: 1))) : null,
          ),
          PopupMenuButton<String>(
            onSelected: (_) async {
              if (await confirm(context, l.clearLogQ, action: l.clearLog, danger: true) && context.mounted) {
                if (await guarded(context, () => s.run((api) => api.clearLog()))) _load(s, day);
              }
            },
            itemBuilder: (_) => [PopupMenuItem(value: 'clear', child: Text(l.clearLog))],
          ),
        ]),
      ),
      Expanded(
        child: FutureBuilder<List<LogEntry>>(
          future: _future,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(errorText(l, snap.error), textAlign: TextAlign.center),
                  TextButton(onPressed: () => _load(s, day), child: Text(l.retry)),
                ]),
              );
            }
            final entries = snap.data!;
            if (entries.isEmpty) return Center(child: Text(l.noLogEntries));
            return RefreshIndicator(
              onRefresh: () async => _load(s, day),
              child: ListView.separated(
                itemCount: entries.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (c, i) {
                  final e = entries[i];
                  return ListTile(
                    leading: Text(e.start.length >= 5 ? e.start.substring(0, 5) : e.start,
                        style: Theme.of(c).textTheme.titleMedium),
                    title: Text('${e.station + 1}. ${s.stationInfo?.nameOf(e.station) ?? ''}'),
                    subtitle: Text(e.program),
                    trailing: Text(e.duration),
                  );
                },
              ),
            );
          },
        ),
      ),
    ]);
  }
}
