import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_models.dart';
import '../../state/controller_session.dart';
import '../util.dart';

class StatusTab extends StatelessWidget {
  const StatusTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final st = s.settings;
    if (st == null) return const Center(child: CircularProgressIndicator());
    final anyRunning = s.stations.any((x) => x.state == StationState.on || x.state == StationState.waiting);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () => guarded(context, s.refreshStatus),
      child: ListView(padding: const EdgeInsets.all(12), children: [
        Card(
          child: Column(children: [
            SwitchListTile(
              secondary: Icon(Icons.power_settings_new, color: st.enabled ? Colors.green : theme.colorScheme.error),
              title: Text(l.systemEnabled),
              subtitle: st.enabled ? null : Text(l.systemOffWarn, style: TextStyle(color: theme.colorScheme.error)),
              value: st.enabled,
              onChanged: s.busy ? null : (v) => guarded(context, () => s.run((api) => api.setSystemEnabled(v))),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.umbrella, color: st.rainDelayActive ? Colors.blue : null),
              title: Text(st.rainDelayActive ? l.rainDelayActive(shortDuration(st.rainDelayRemaining)) : l.rainDelay),
              subtitle: st.rainSensed ? Text(l.rainSensed) : null,
              trailing: st.rainDelayActive
                  ? TextButton(
                      onPressed: () => guarded(context, () => s.run((api) => api.setRainDelay(0))),
                      child: Text(l.cancelRainDelay))
                  : const Icon(Icons.chevron_right),
              onTap: () async {
                final h = await askNumber(context, '${l.setRainDelay} (${l.hoursLabel})', initial: 24, max: 720);
                if (h != null && context.mounted) {
                  await guarded(context, () => s.run((api) => api.setRainDelay(h)));
                }
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(l.deviceTime),
              subtitle: Text(_fmtDeviceTime(st)),
              trailing: st.cpuTemp.isEmpty ? null : Text('${l.cpuTemp} ${st.cpuTemp}°${st.tempUnit}'),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Card(
              margin: EdgeInsets.zero,
              child: SwitchListTile(
                title: Text(l.manualMode),
                subtitle: Text(l.manualModeHint, style: theme.textTheme.bodySmall),
                value: st.manualMode,
                onChanged: s.busy ? null : (v) => guarded(context, () => s.run((api) => api.setManualMode(v))),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              minimumSize: const Size(110, 72),
            ),
            onPressed: !anyRunning || s.busy
                ? null
                : () async {
                    if (await confirm(context, l.stopAllQ, action: l.stopAll, danger: true) && context.mounted) {
                      await guarded(context, () => s.run((api) => api.stopAll()));
                    }
                  },
            icon: const Icon(Icons.stop_circle_outlined),
            label: Text(l.stopAll),
          ),
        ]),
        const SizedBox(height: 8),
        for (final station in s.stations) _StationTile(station: station, manual: st.manualMode),
      ]),
    );
  }

  static String _fmtDeviceTime(ControllerSettings st) {
    final d = st.deviceDateTime;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _StationTile extends StatelessWidget {
  const _StationTile({required this.station, required this.manual});

  final StationStatus station;
  final bool manual;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final (color, label, icon) = switch (station.state) {
      StationState.on => (Colors.blue, l.stationOn, Icons.water_drop),
      StationState.waiting => (Colors.orange, l.stationWaiting, Icons.hourglass_top),
      StationState.off => (Colors.grey, l.stationOff, Icons.water_drop_outlined),
      StationState.disabled => (Colors.grey, l.stationDisabled, Icons.block),
    };
    final details = <String>[
      label,
      if (station.isMaster) l.master,
      if (station.programName.isNotEmpty) station.programName,
      if (station.remainingSec > 0) l.remaining(clock(station.remainingSec)),
    ];
    final canToggle = manual && !station.isMaster && station.state != StationState.disabled;
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(icon, color: color),
        ),
        title: Text('${station.sid + 1}. ${station.name}'),
        subtitle: Text(details.join(' · ')),
        trailing: canToggle
            ? (station.state == StationState.on
                ? FilledButton.tonal(
                    onPressed: () => guarded(context, () => s.run((api) => api.setStation(station.sid, false))),
                    child: Text(l.stop))
                : FilledButton(
                    onPressed: () => _start(context, s),
                    child: Text(l.start)))
            : null,
      ),
    );
  }

  Future<void> _start(BuildContext context, ControllerSession s) async {
    final l = context.l;
    final minutes = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.startStation(station.name), style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in const [5, 10, 15, 20, 30, 45, 60])
                ActionChip(label: Text('$m min'), onPressed: () => Navigator.pop(c, m)),
              ActionChip(
                avatar: const Icon(Icons.edit, size: 18),
                label: Text(l.minutesLabel),
                onPressed: () async {
                  final v = await askNumber(c, l.minutesLabel, initial: 10, min: 1, max: 1440);
                  if (v != null && c.mounted) Navigator.pop(c, v);
                },
              ),
              ActionChip(label: Text(l.untilStopped), onPressed: () => Navigator.pop(c, 0)),
            ]),
          ]),
        ),
      ),
    );
    if (minutes == null || !context.mounted) return;
    await guarded(context, () => s.run((api) => api.setStation(station.sid, true, seconds: minutes * 60)));
  }
}
