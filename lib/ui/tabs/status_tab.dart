import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_models.dart';
import '../../state/controller_session.dart';
import '../theme.dart';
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

    final running = [
      for (final x in s.stations)
        if (x.state == StationState.on) x,
    ];
    final waiting = s.stations.where((x) => x.state == StationState.waiting).length;

    Future<void> rainDelayTap() async {
      if (st.rainDelayActive) {
        await guarded(context, () => s.run((api) => api.setRainDelay(0)));
        return;
      }
      final h = await askNumber(context, '${l.setRainDelay} (${l.hoursLabel})', initial: 24, max: 720);
      if (h != null && context.mounted) {
        await guarded(context, () => s.run((api) => api.setRainDelay(h)));
      }
    }

    return RefreshIndicator(
      onRefresh: () => guarded(context, s.refreshStatus),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _OverviewCard(settings: st, running: running, waiting: waiting, deviceTime: _fmtDeviceTime(st)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              _ControlTile(
                icon: Icons.power_settings_new_rounded,
                label: l.systemShort,
                value: st.enabled ? l.stateOn : l.stateOff,
                active: st.enabled,
                trailing: Switch(
                  value: st.enabled,
                  onChanged: s.busy ? null : (v) => guarded(context, () => s.run((api) => api.setSystemEnabled(v))),
                ),
              ),
              _ControlTile(
                icon: Icons.pan_tool_alt_outlined,
                label: l.manualMode,
                value: st.manualMode ? l.manualShort : l.autoShort,
                active: st.manualMode,
                trailing: Switch(
                  value: st.manualMode,
                  onChanged: s.busy ? null : (v) => guarded(context, () => s.run((api) => api.setManualMode(v))),
                ),
              ),
              _ControlTile(
                icon: Icons.umbrella_rounded,
                label: l.rainDelay,
                value: st.rainDelayActive
                    ? shortDuration(st.rainDelayRemaining)
                    : (st.rainSensed ? l.rainSensed : l.noneShort),
                active: st.rainDelayActive,
                trailing: Icon(st.rainDelayActive ? Icons.close_rounded : Icons.chevron_right_rounded),
                onTap: s.busy ? null : rainDelayTap,
              ),
              _ControlTile(
                icon: Icons.stop_circle_outlined,
                label: l.stopAll,
                value: anyRunning ? l.statusWatering : l.statusIdle,
                danger: true,
                active: anyRunning,
                onTap: !anyRunning || s.busy
                    ? null
                    : () async {
                        if (await confirm(context, l.stopAllQ, action: l.stopAll, danger: true) && context.mounted) {
                          await guarded(context, () => s.run((api) => api.stopAll()));
                        }
                      },
              ),
            ],
          ),
          if (!st.manualMode)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                l.manualModeHint,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(l.stationsHeader, style: theme.textTheme.titleMedium),
          ),
          for (final station in s.stations) _StationTile(station: station, manual: st.manualMode),
        ],
      ),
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
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final sc = SipColors.of(context);
    final (bg, fg, label, icon) = switch (station.state) {
      StationState.on => (sc.watering, sc.onWatering, l.stationOn, Icons.water_drop_rounded),
      StationState.waiting => (sc.waiting, sc.onWaiting, l.stationWaiting, Icons.hourglass_top_rounded),
      StationState.off => (c.surfaceContainerHighest, c.onSurfaceVariant, l.stationOff, Icons.water_drop_outlined),
      StationState.disabled => (c.surfaceContainerHighest, c.outline, l.stationDisabled, Icons.block),
    };
    final details = <String>[
      label,
      if (station.isMaster) l.master,
      if (station.programName.isNotEmpty) station.programName,
    ];
    final active = station.state == StationState.on || station.state == StationState.waiting;
    final canToggle = manual && !station.isMaster && station.state != StationState.disabled;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: station.state == StationState.on ? sc.watering.withValues(alpha: .45) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: fg),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${station.sid + 1}. ${station.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    details.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: active ? fg : c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (station.remainingSec > 0)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  clock(station.remainingSec),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            if (canToggle) ...[
              const SizedBox(width: 8),
              station.state == StationState.on
                  ? FilledButton.tonalIcon(
                      onPressed: () => guarded(context, () => s.run((api) => api.setStation(station.sid, false))),
                      icon: const Icon(Icons.stop_rounded),
                      label: Text(l.stop),
                    )
                  : FilledButton.icon(
                      onPressed: () => _start(context, s),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l.start),
                    ),
            ],
          ],
        ),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.startStation(station.name), style: Theme.of(c).textTheme.titleLarge),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (minutes == null || !context.mounted) return;
    await guarded(context, () => s.run((api) => api.setStation(station.sid, true, seconds: minutes * 60)));
  }
}

/// Hero card: what the controller is doing right now.
class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.settings, required this.running, required this.waiting, required this.deviceTime});

  final ControllerSettings settings;
  final List<StationStatus> running;
  final int waiting;
  final String deviceTime;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    final (IconData icon, String title, String subtitle, List<Color> colors) = !settings.enabled
        ? (
            Icons.power_off_rounded,
            l.statusOff,
            l.systemOffWarn,
            dark
                ? [const Color(0xFF5C1E1E), const Color(0xFF3A1414)]
                : [const Color(0xFFD84343), const Color(0xFFA32222)],
          )
        : running.isNotEmpty
        ? (
            Icons.water_drop_rounded,
            l.statusWatering,
            running.map((x) => x.name).join(', ') +
                (running.first.remainingSec > 0 ? ' · ${l.remaining(clock(running.first.remainingSec))}' : ''),
            dark
                ? [const Color(0xFF1A4A80), const Color(0xFF0F2D52)]
                : [const Color(0xFF2F8BEA), const Color(0xFF1560B8)],
          )
        : settings.rainDelayActive
        ? (
            Icons.umbrella_rounded,
            l.rainDelay,
            l.rainDelayActive(shortDuration(settings.rainDelayRemaining)),
            dark
                ? [const Color(0xFF2E3A4A), const Color(0xFF1C2530)]
                : [const Color(0xFF5B7A99), const Color(0xFF3E5873)],
          )
        : (
            Icons.eco_rounded,
            l.statusIdle,
            l.statusIdleHint,
            dark
                ? [const Color(0xFF1F5130), const Color(0xFF12321D)]
                : [const Color(0xFF2E9D4F), const Color(0xFF1B6B34)],
          );

    const onHero = Colors.white;
    final meta = theme.textTheme.bodySmall?.copyWith(color: onHero.withValues(alpha: .85));
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: onHero.withValues(alpha: .18), shape: BoxShape.circle),
                child: Icon(icon, color: onHero, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.headlineSmall?.copyWith(color: onHero)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(color: onHero.withValues(alpha: .92)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _HeroChip(icon: Icons.schedule_rounded, text: deviceTime, style: meta),
              if (waiting > 0) _HeroChip(icon: Icons.hourglass_top_rounded, text: l.nWaiting(waiting), style: meta),
              if (settings.cpuTemp.isNotEmpty)
                _HeroChip(
                  icon: Icons.thermostat_rounded,
                  text: '${settings.cpuTemp}°${settings.tempUnit}',
                  style: meta,
                ),
              if (settings.rainSensed) _HeroChip(icon: Icons.grain_rounded, text: l.rainSensed, style: meta),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.text, this.style});
  final IconData icon;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: style?.color),
        const SizedBox(width: 5),
        Text(text, style: style),
      ],
    ),
  );
}

/// Square-ish quick control on the status grid.
class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final Color bg, fg;
    if (danger) {
      bg = active ? c.errorContainer : c.surfaceContainerLow;
      fg = active ? c.onErrorContainer : c.onSurfaceVariant;
    } else {
      bg = active ? c.primaryContainer : c.surfaceContainerLow;
      fg = active ? c.onPrimaryContainer : c.onSurfaceVariant;
    }
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: danger && active ? c.error : fg),
                  const Spacer(),
                  if (trailing != null)
                    SizedBox(
                      height: 32,
                      child: FittedBox(
                        child: IconTheme.merge(
                          data: IconThemeData(color: fg),
                          child: trailing!,
                        ),
                      ),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(color: fg.withValues(alpha: .85)),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: active && !danger ? c.onPrimaryContainer : c.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
