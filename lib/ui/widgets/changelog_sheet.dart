import 'package:material_ui/material_ui.dart';

import '../../core/update/changelog.dart';
import '../../l10n/app_localizations.dart';
import '../theme.dart';
import '../util.dart';

/// Bottom sheet listing what each version changed, newest first.
///
/// [log] may still be loading (a request to the controller); [fallbackText]
/// is shown when it has nothing (releases made before changelogs existed).
Future<void> showChangelog(
  BuildContext context, {
  required String title,
  required Future<Changelog> log,
  String fallbackText = '',
  String? action,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        minChildSize: .3,
        maxChildSize: .92,
        builder: (c, scroll) => ChangelogView(
          title: title,
          log: log,
          fallbackText: fallbackText,
          scroll: scroll,
          action: action,
        ),
      ),
    );

class ChangelogView extends StatelessWidget {
  const ChangelogView({
    super.key,
    required this.title,
    required this.log,
    this.fallbackText = '',
    this.scroll,
    this.action,
  });

  final String title;
  final Future<Changelog> log;
  final String fallbackText;
  final ScrollController? scroll;

  /// Text of a button that closes the sheet ("Got it"); none when null.
  final String? action;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = SipColors.of(context);
    return FutureBuilder<Changelog>(
      future: log,
      builder: (context, snap) {
        final releases = [for (final r in snap.data?.releases ?? const <ReleaseNotes>[]) if (r.changes.isNotEmpty) r];
        final loading = snap.connectionState != ConnectionState.done;
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.ink)),
            const SizedBox(height: 8),
            if (loading)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else if (releases.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  fallbackText.trim().isNotEmpty ? plainNotes(fallbackText) : l.changelogEmpty,
                  style: TextStyle(fontSize: 15, color: p.ink2, height: 1.4),
                ),
              )
            else
              for (final r in releases) _Release(release: r),
            if (action != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: () => Navigator.maybePop(context), child: Text(action!)),
            ],
          ],
        );
      },
    );
  }
}

class _Release extends StatelessWidget {
  const _Release({required this.release});
  final ReleaseNotes release;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = SipColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(l.changelogVersion(release.version),
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink)),
          const SizedBox(width: 10),
          Text(_date(release.date), style: TextStyle(fontSize: 13, color: p.ink2)),
        ]),
        for (final (kind, items) in release.groups) ...[
          const SizedBox(height: 10),
          Row(children: [
            Icon(_icon(kind), size: 17, color: _tint(kind, p)),
            const SizedBox(width: 6),
            Text(_title(l, kind),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .3, color: _tint(kind, p))),
          ]),
          for (final c in items)
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7, right: 10),
                  child: Container(
                      width: 5, height: 5, decoration: BoxDecoration(color: p.ink2, shape: BoxShape.circle)),
                ),
                Expanded(child: Text(sentence(c.text), style: TextStyle(fontSize: 15, color: p.ink, height: 1.35))),
              ]),
            ),
        ],
      ]),
    );
  }

  static String _date(String ymd) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(ymd);
    return m == null ? ymd : '${m[3]}/${m[2]}/${m[1]}';
  }

  static IconData _icon(ChangeKind k) => switch (k) {
        ChangeKind.breaking => Icons.priority_high_rounded,
        ChangeKind.feature => Icons.auto_awesome_rounded,
        ChangeKind.fix => Icons.build_rounded,
        ChangeKind.performance => Icons.speed_rounded,
        ChangeKind.other => Icons.more_horiz_rounded,
      };

  static Color _tint(ChangeKind k, SipColors p) => switch (k) {
        ChangeKind.breaking => p.danger,
        ChangeKind.feature => p.accent,
        ChangeKind.fix => p.onWaiting,
        ChangeKind.performance => p.onWatering,
        ChangeKind.other => p.ink2,
      };

  static String _title(AppLocalizations l, ChangeKind k) => switch (k) {
        ChangeKind.breaking => l.chBreaking,
        ChangeKind.feature => l.chFeature,
        ChangeKind.fix => l.chFix,
        ChangeKind.performance => l.chPerf,
        ChangeKind.other => l.chOther,
      };
}

/// "añadir avisos" → "Añadir avisos".
String sentence(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Release notes in Markdown as plain text for older releases.
String plainNotes(String md) => md
    .replaceAll(RegExp(r'\r'), '')
    .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
    .replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m[1]!)
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1]!)
    .replaceAll(RegExp(r'^[ \t]*[-*][ \t]+', multiLine: true), '• ')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();
