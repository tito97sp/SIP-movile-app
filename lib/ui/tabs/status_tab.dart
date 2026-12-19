import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_models.dart';
import '../../state/controller_session.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/event_widgets.dart';
import '../widgets/package_card.dart';

class StatusTab extends StatelessWidget {
  const StatusTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final st = s.settings;
    if (st == null) return const Center(child: CircularProgressIndicator());
    final p = SipColors.of(context);
    final anyRunning = s.stations.any((x) => x.state == StationState.on || x.state == StationState.waiting);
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
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          const PackageCard(),
          const EventsCard(),
          _OverviewCard(settings: st, running: running, waiting: waiting, deviceTime: _fmtDeviceTime(st)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ControlTile(
                  icon: Icons.power_settings_new_rounded,
                  tint: p.accent,
                  label: l.systemShort,
                  value: st.enabled ? l.stateOn : l.stateOff,
                  trailing: Switch(
                    value: st.enabled,
                    onChanged: s.busy ? null : (v) => guarded(context, () => s.run((api) => api.setSystemEnabled(v))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ControlTile(
                  icon: Icons.touch_app_rounded,
                  tint: SipTones.plum,
                  label: l.manualMode,
                  value: st.manualMode ? l.manualShort : l.autoShort,
                  trailing: Switch(
                    value: st.manualMode,
                    onChanged: s.busy ? null : (v) => guarded(context, () => s.run((api) => api.setManualMode(v))),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ControlTile(
                  icon: Icons.umbrella_rounded,
                  tint: p.onWatering,
                  label: l.rainDelay,
                  value: st.rainDelayActive
                      ? shortDuration(st.rainDelayRemaining)
                      : (st.rainSensed ? l.rainSensed : l.noneShort),
                  trailing: Icon(st.rainDelayActive ? Icons.close_rounded : Icons.chevron_right_rounded, color: p.ink2),
                  onTap: s.busy ? null : rainDelayTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ControlTile(
                  icon: Icons.stop_rounded,
                  tint: p.danger,
                  label: l.stopAll,
                  value: anyRunning ? l.statusWatering : l.statusIdle,
                  highlight: anyRunning,
                  onTap: !anyRunning || s.busy
                      ? null
                      : () async {
                          if (await confirm(context, l.stopAllQ, action: l.stopAll, danger: true) && context.mounted) {
                            await guarded(context, () => s.run((api) => api.stopAll()));
                          }
                        },
                ),
              ),
            ],
          ),
          SectionLabel(
            l.stationsHeader,
            trailing: st.manualMode
                ? null
                : Text(
                    l.autoShort,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.ink2),
                  ),
          ),
          GroupCard(
            indent: 72,
            children: [for (final station in s.stations) _StationRow(station: station, manual: st.manualMode)],
          ),
          if (!st.manualMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: Text(l.manualModeHint, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
    );
  }

  static String _fmtDeviceTime(ControllerSettings st) {
    final d = st.deviceDateTime;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({required this.station, required this.manual});

  final StationStatus station;
  final bool manual;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.read<ControllerSession>();
    final p = SipColors.of(context);
    final (bg, fg, label, icon) = switch (station.state) {
      StationState.on => (p.watering, p.onWatering, l.stationOn, Icons.water_drop_rounded),
      StationState.waiting => (p.waiting, p.onWaiting, l.stationWaiting, Icons.hourglass_top_rounded),
      StationState.off => (p.cardAlt, p.ink2, l.stationOff, Icons.water_drop_outlined),
      StationState.disabled => (p.cardAlt, p.ink2.withValues(alpha: .6), l.stationDisabled, Icons.block_rounded),
    };
    final details = <String>[
      label,
      if (station.isMaster) l.master,
      if (station.programName.isNotEmpty) station.programName,
    ];
    final active = station.state == StationState.on || station.state == StationState.waiting;
    final canToggle = manual && !station.isMaster && station.state != StationState.disabled;
    final on = station.state == StationState.on;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          IconBadge(icon: icon, bg: bg, fg: fg, size: 42),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  station.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  '${station.sid + 1} · ${details.join(' · ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: active ? fg : p.ink2),
                ),
              ],
            ),
          ),
          if (station.remainingSec > 0)
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 4),
              child: Text(
                clock(station.remainingSec),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: fg,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          if (canToggle) ...[
            const SizedBox(width: 8),
            _RoundButton(
              icon: on ? Icons.stop_rounded : Icons.play_arrow_rounded,
              bg: on ? p.dangerSoft : p.accentSoft,
              fg: on ? p.danger : p.accent,
              tooltip: on ? l.stop : l.start,
              onTap: on
                  ? () => guarded(context, () => s.run((api) => api.setStation(station.sid, false)))
                  : () => _start(context, s),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _start(BuildContext context, ControllerSession s) async {
    final l = context.l;
    final minutes = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.startStation(station.name), style: Theme.of(c).textTheme.headlineSmall),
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

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final Color bg;
  final Color fg;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 42, height: 42, child: Icon(icon, color: fg, size: 24)),
      ),
    ),
  );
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
    final dark = Theme.of(context).brightness == Brightness.dark;

    final watering = running.isNotEmpty;
    final remaining = watering ? running.first.remainingSec : 0;
    final (IconData icon, String title, String subtitle, List<Color> colors) = !settings.enabled
        ? (Icons.power_off_rounded, l.statusOff, l.systemOffWarn, SipTones.heroOff)
        : watering
        ? (
            Icons.water_drop_rounded,
            l.statusWatering,
            running.map((x) => x.name).join(', '),
            SipTones.heroWatering,
          )
        : settings.rainDelayActive
        ? (
            Icons.umbrella_rounded,
            l.rainDelay,
            l.rainDelayActive(shortDuration(settings.rainDelayRemaining)),
            SipTones.heroRain,
          )
        : (Icons.spa_outlined, l.statusIdle, l.statusIdleHint, SipTones.heroIdle);
    final grad = dark ? [for (final c in colors) Color.lerp(c, Colors.black, .35)!] : colors;

    const white = Colors.white;
    final soft = white.withValues(alpha: .82);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: grad),
        boxShadow: [
          BoxShadow(
            color: grad.last.withValues(alpha: dark ? 0 : .18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: white, size: 18),
              const SizedBox(width: 6),
              Text(
                deviceTime,
                style: TextStyle(color: soft, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (settings.cpuTemp.isNotEmpty)
                Text(
                  '${settings.cpuTemp}°${settings.tempUnit}',
                  style: TextStyle(color: soft, fontSize: 13, fontWeight: FontWeight.w700),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: soft, fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (remaining > 0)
                Text(
                  clock(remaining),
                  style: const TextStyle(
                    color: white,
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -1.5,
                    height: 1,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          if (waiting > 0 || settings.rainSensed) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (waiting > 0) _HeroChip(icon: Icons.hourglass_top_rounded, text: l.nWaiting(waiting)),
                if (settings.rainSensed) _HeroChip(icon: Icons.grain_rounded, text: l.rainSensed),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// Quick control tile: white card, tinted icon badge, label + value, optional switch/chevron.
class _ControlTile extends StatelessWidget {
  const _ControlTile({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    return Material(
      color: highlight ? p.dangerSoft : p.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(icon: icon, bg: tint.withValues(alpha: .14), fg: tint, size: 36),
                  const Spacer(),
                  if (trailing != null) SizedBox(height: 32, child: FittedBox(child: trailing)),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.ink2),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                  color: highlight ? p.danger : p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
