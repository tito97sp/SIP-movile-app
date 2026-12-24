import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/model/controller_models.dart';
import '../../core/model/schedule.dart';
import '../../l10n/app_localizations.dart';
import '../../state/controller_session.dart';
import '../tabs/programs_tab.dart' show programTitle;
import '../theme.dart';
import '../util.dart';

// One colour per program, in this order: neighbours stay distinguishable with
// colour blindness. Programs past the last one share the neutral tone.
const _programLight = [
  Color(0xFF3A7BB5), Color(0xFFC2852F), Color(0xFF8A62A8), Color(0xFF2F9068),
  Color(0xFF5B66B8), Color(0xFF7F8A2E), Color(0xFFA8527F),
];
const _programDark = [
  Color(0xFF5C97CC), Color(0xFFB9812F), Color(0xFFA07CC0), Color(0xFF3FA277),
  Color(0xFF7A86D6), Color(0xFF8C9738), Color(0xFFBF6C97),
];

const double _nameWidth = 104;
const double _rowHeight = 44;

/// The day timeline of SIP's home page: one row per station, 24 hours across,
/// with what was watered (log) and what the programs will water.
class WateringCalendar extends StatefulWidget {
  const WateringCalendar({super.key});

  @override
  State<WateringCalendar> createState() => _WateringCalendarState();
}

class _WateringCalendarState extends State<WateringCalendar> {
  /// Null follows the controller's current day.
  DateTime? _picked;
  List<LogEntry> _log = const [];
  Object? _error;
  bool _loading = false;
  int _request = 0;
  Object? _loadedFor;

  static DateTime _today(ControllerSession s) {
    final d = s.settings?.deviceDateTime ?? DateTime.now();
    return DateTime.utc(d.year, d.month, d.day);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs on every status poll: read the log again only when the day changes,
    // a station starts or stops, or the link comes back.
    final s = context.watch<ControllerSession>();
    final day = _picked ?? _today(s);
    final key = (day, day == _today(s) ? '${s.settings?.stationBits}' : '', s.state);
    if (key != _loadedFor) {
      if (_loadedFor case (final DateTime d, _, _) when d != day) _log = const [];
      _loadedFor = key;
      _load(s, day);
    }
  }

  Future<void> _load(ControllerSession s, DateTime day) async {
    final request = ++_request;
    _error = null;
    if (day.isAfter(_today(s))) {
      _log = const [];
      _loading = false;
      return;
    }
    _loading = true;
    List<LogEntry>? log;
    Object? error;
    try {
      log = await s.api.log(day);
    } catch (e) {
      error = e;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _loading = false;
      _error = error;
      if (log != null) _log = log;
    });
  }

  void _show(ControllerSession s, DateTime day) {
    final today = _today(s);
    setState(() {
      _picked = day == today ? null : day;
      _log = const [];
      _loadedFor = (day, day == today ? '${s.settings?.stationBits}' : '', s.state);
      _load(s, day);
    });
  }

  List<WateringSlot> _slots(ControllerSession s, DateTime day, DateTime today, int nowSeconds) {
    final settings = s.settings;
    final options = s.options;
    final fullWater = [
      for (final b in (s.config?.stations['iw'] as List? ?? const [])) (b as num).toInt(),
    ];
    final ignoreRain = s.stationInfo?.ignoreRain ?? const <int>[];
    return [
      if (!day.isAfter(today))
        for (final e in _log) WateringSlot.fromLog(e, day, s.programs),
      if (!day.isBefore(today))
        for (final slot in planDay(
          day: day,
          programs: s.programs,
          stations: s.stationCount,
          sequential: options?.sequential ?? true,
          stationDelay: options?.stationDelay ?? 0,
          master: options?.master ?? 0,
          waterLevel: options?.waterLevel ?? 100,
          ignoresWaterLevel: (sid) => StationInfo.bit(fullWater, sid),
          suppressed: (sid, at) =>
              settings != null &&
              settings.rainDelayActive &&
              at >= settings.deviceTime &&
              at < settings.rainDelayUntil &&
              !StationInfo.bit(ignoreRain, sid),
        ))
          if (day != today || slot.end > nowSeconds) slot,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final p = SipColors.of(context);
    final today = _today(s);
    final day = _picked ?? today;
    final now = (s.settings?.deviceTime ?? 0) % 86400;
    final slots = _slots(s, day, today, now);
    final shown = {for (final x in s.stations) x.sid};
    final visible = [
      for (final x in slots)
        if (shown.contains(x.station)) x,
    ];
    final notice = day.isBefore(today) ? null : _notice(l, s, day);
    final small = TextStyle(fontSize: 13, color: p.ink2);

    return RefreshIndicator(
      onRefresh: () => _load(s, day),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _DayBar(
            day: day,
            isToday: day == today,
            onChanged: (d) => _show(s, d),
            onToday: () => _show(s, today),
          ),
          if (notice != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: p.waiting, borderRadius: BorderRadius.circular(16)),
              child: Text(notice, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.onWaiting)),
            ),
          Container(
            decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
            clipBehavior: Clip.antiAlias,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  SizedBox(height: 2, child: _loading ? const LinearProgressIndicator() : null),
                  Padding(
                    padding: const EdgeInsets.only(left: _nameWidth, right: 14, top: 8),
                    child: CustomPaint(
                      size: const Size(double.infinity, 22),
                      painter: _HoursPainter(p.ink2, DefaultTextStyle.of(context).style.fontFamily),
                    ),
                  ),
                  for (final (i, st) in s.stations.indexed)
                    _StationTimeline(
                      name: st.name,
                      shaded: i.isEven,
                      slots: [
                        for (final x in visible)
                          if (x.station == st.sid) x,
                      ],
                      now: day == today ? now : null,
                      colorOf: (x) => _color(context, x),
                      describe: (x) => _describe(l, s, x),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          if (_error != null)
            Row(
              children: [
                Expanded(child: Text('${l.calLogOff} ${errorText(l, _error)}', style: small)),
                TextButton(onPressed: () => _show(s, day), child: Text(l.retry)),
              ],
            ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            _loading || _error != null
                ? const SizedBox.shrink()
                : Center(child: Text(l.calNone, style: small.copyWith(fontSize: 14)))
          else
            _Legend(
              entries: _legend(context, l, s, visible),
              done: visible.any((x) => !x.planned),
              planned: visible.any((x) => x.planned),
            ),
        ],
      ),
    );
  }

  static String? _notice(AppLocalizations l, ControllerSession s, DateTime day) {
    final st = s.settings;
    if (st == null) return null;
    if (!st.enabled) return l.calSystemOff;
    if (st.manualMode) return l.calManual;
    if (st.rainDelayActive && day.millisecondsSinceEpoch ~/ 1000 < st.rainDelayUntil) {
      final until = DateTime.fromMillisecondsSinceEpoch(st.rainDelayUntil * 1000, isUtc: true);
      return l.calRain('${until.day}/${until.month} ${hhmm(until.hour * 60 + until.minute)}');
    }
    return null;
  }

  /// SIP's own names for waterings started by hand (when it runs in English).
  static bool _byHand(WateringSlot x) => x.label == 'Manual' || x.label == 'Run-once';

  static Color _color(BuildContext context, WateringSlot x) {
    final tones = Theme.of(context).brightness == Brightness.dark ? _programDark : _programLight;
    final i = x.program;
    if (i != null && i < tones.length) return tones[i];
    return i == null && _byHand(x) ? SipTones.clay : SipTones.slate;
  }

  static String _programName(AppLocalizations l, ControllerSession s, WateringSlot x) {
    final i = x.program;
    if (i != null && i < s.programs.length) return programTitle(l, s.programs[i], i);
    return switch (x.label) {
      'Manual' => l.manualMode,
      'Run-once' => l.tabRunOnce,
      _ => int.tryParse(x.label) != null ? l.programUnnamed(x.label) : x.label,
    };
  }

  static _SlotText _describe(AppLocalizations l, ControllerSession s, WateringSlot x) => (
    time: '${hhmm((x.start / 60).floor())} – ${hhmm((x.end / 60).floor())}',
    detail: '${_programName(l, s, x)} · ${x.planned ? l.calPlanned : l.calDone}',
    duration: clock(x.seconds),
  );

  static Map<String, Color> _legend(
    BuildContext context,
    AppLocalizations l,
    ControllerSession s,
    List<WateringSlot> slots,
  ) {
    final sorted = [...slots]..sort((a, b) => (a.program ?? 1 << 20).compareTo(b.program ?? 1 << 20));
    return {for (final x in sorted) _programName(l, s, x): _color(context, x)};
  }
}

typedef _SlotText = ({String time, String detail, String duration});

class _DayBar extends StatelessWidget {
  const _DayBar({required this.day, required this.isToday, required this.onChanged, required this.onToday});
  final DateTime day;
  final bool isToday;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = SipColors.of(context);
    final date = MaterialLocalizations.of(context).formatFullDate(day);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: l.calPrevDay,
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => onChanged(day.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime(day.year, day.month, day.day),
                  firstDate: DateTime(2015),
                  lastDate: DateTime(day.year + 5, 12, 31),
                );
                if (d != null) onChanged(DateTime.utc(d.year, d.month, d.day));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date[0].toUpperCase()}${date.substring(1)}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.ink),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l.calNextDay,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () => onChanged(day.add(const Duration(days: 1))),
          ),
          TextButton(onPressed: isToday ? null : onToday, child: Text(l.calToday)),
        ],
      ),
    );
  }
}

class _StationTimeline extends StatelessWidget {
  const _StationTimeline({
    required this.name,
    required this.shaded,
    required this.slots,
    required this.now,
    required this.colorOf,
    required this.describe,
  });
  final String name;
  final bool shaded;
  final List<WateringSlot> slots;
  final int? now;
  final Color Function(WateringSlot) colorOf;
  final _SlotText Function(WateringSlot) describe;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    final ordered = [...slots]..sort((a, b) => a.start.compareTo(b.start));
    return Semantics(
      label: [
        name,
        for (final x in ordered) '${describe(x).time}, ${describe(x).detail}',
      ].join('. '),
      button: ordered.isNotEmpty,
      excludeSemantics: true,
      onTap: ordered.isEmpty ? null : () => _details(context, ordered),
      child: InkWell(
        // Short waterings are too thin to hit: the whole row opens the times.
        onTap: ordered.isEmpty ? null : () => _details(context, ordered),
        child: Container(
          height: _rowHeight,
          color: shaded ? p.background.withValues(alpha: .55) : null,
          padding: const EdgeInsets.only(right: 14),
          child: Row(
            children: [
              SizedBox(
                width: _nameWidth,
                child: Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, height: 1.15, fontWeight: FontWeight.w600, color: p.ink),
                  ),
                ),
              ),
              Expanded(
                child: CustomPaint(
                  size: const Size(double.infinity, _rowHeight),
                  painter: _RowPainter(
                    slots: [for (final x in ordered) (x, colorOf(x))],
                    now: now,
                    grid: p.line,
                    nowColor: p.danger,
                    surface: p.card,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _details(BuildContext context, List<WateringSlot> ordered) {
    final rows = [for (final x in ordered) (describe(x), colorOf(x), x.planned)];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(name, style: Theme.of(c).textTheme.headlineSmall),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final (text, color, planned) in rows)
                      ListTile(
                        leading: _Swatch(color: color, planned: planned),
                        title: Text(text.time),
                        subtitle: Text(text.detail),
                        trailing: Text(text.duration),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.entries, required this.done, required this.planned});
  final Map<String, Color> entries;
  final bool done;
  final bool planned;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = SipColors.of(context);
    Widget item(String text, Color color, {bool hatched = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Swatch(color: color, planned: hatched),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 18, runSpacing: 10, children: [for (final e in entries.entries) item(e.key, e.value)]),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              if (done) item(l.calDone, p.ink2),
              if (planned) item(l.calPlanned, p.ink2, hatched: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.planned});
  final Color color;
  final bool planned;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(22, 14), painter: _SwatchPainter(color, planned));
}

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.color, this.planned);
  final Color color;
  final bool planned;

  @override
  void paint(Canvas canvas, Size size) => _paintSlot(canvas, Offset.zero & size, color, planned);

  @override
  bool shouldRepaint(_SwatchPainter old) => old.color != color || old.planned != planned;
}

/// Solid when done, diagonal stripes when planned (as on SIP's web page).
void _paintSlot(Canvas canvas, Rect rect, Color color, bool planned) {
  final shape = RRect.fromRectAndRadius(rect, Radius.circular(rect.width < 8 ? rect.width / 4 : 4));
  canvas.drawRRect(shape, Paint()..color = color);
  if (!planned) return;
  final stripe = Paint()
    ..color = Colors.white.withValues(alpha: .42)
    ..strokeWidth = 2.5;
  canvas
    ..save()
    ..clipRRect(shape);
  for (var x = rect.left - rect.height; x < rect.right; x += 7) {
    canvas.drawLine(Offset(x, rect.bottom), Offset(x + rect.height, rect.top), stripe);
  }
  canvas.restore();
}

/// Hours between labelled grid lines: as many as fit.
int _hourStep(double width) => width >= 900 ? 1 : (width >= 450 ? 2 : 4);

class _HoursPainter extends CustomPainter {
  const _HoursPainter(this.color, this.fontFamily);
  final Color color;
  final String? fontFamily;

  @override
  void paint(Canvas canvas, Size size) {
    for (var h = 0; h <= 24; h += _hourStep(size.width)) {
      final text = TextPainter(
        text: TextSpan(
          text: h.toString().padLeft(2, '0'),
          style: TextStyle(fontFamily: fontFamily, fontSize: 11, fontWeight: FontWeight.w700, color: color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(size.width * h / 24 - text.width / 2, 2));
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_HoursPainter old) => old.color != color || old.fontFamily != fontFamily;
}

class _RowPainter extends CustomPainter {
  const _RowPainter({
    required this.slots,
    required this.now,
    required this.grid,
    required this.nowColor,
    required this.surface,
  });
  final List<(WateringSlot, Color)> slots;
  final int? now;
  final Color grid;
  final Color nowColor;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    double x(int seconds) => size.width * seconds.clamp(0, 86400) / 86400;
    final line = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var h = 0; h <= 24; h += _hourStep(size.width)) {
      canvas.drawLine(Offset(x(h * 3600), 0), Offset(x(h * 3600), size.height), line);
    }
    for (final (slot, color) in slots) {
      // Even a one-minute watering must be visible.
      final left = x(slot.start).clamp(0.0, size.width - 4);
      final right = x(slot.end) < left + 4 ? left + 4 : x(slot.end);
      final rect = Rect.fromLTRB(left, 11, right, size.height - 11);
      canvas.drawRect(rect.inflate(1), Paint()..color = surface); // gap between touching slots
      _paintSlot(canvas, rect, color, slot.planned);
    }
    if (now case final n?) {
      canvas.drawLine(
        Offset(x(n), 0),
        Offset(x(n), size.height),
        Paint()
          ..color = nowColor
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RowPainter old) => true;
}
