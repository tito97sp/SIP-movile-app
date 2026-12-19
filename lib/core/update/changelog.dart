import 'dart:convert';

import 'update_service.dart';

/// One change of a release, from a Conventional Commit
/// (`feat(ble): reconnect after a restart (#12)`), written by CI with
/// tool/changelog.py in this repository and tools/changelog.py in SIP.
class ChangeEntry {
  const ChangeEntry({required this.type, required this.text, this.scope = '', this.pr, this.breaking = false});

  factory ChangeEntry.fromJson(Map<String, dynamic> j) => ChangeEntry(
        type: '${j['type'] ?? 'other'}',
        text: '${j['text'] ?? ''}',
        scope: '${j['scope'] ?? ''}',
        pr: (j['pr'] as num?)?.toInt(),
        breaking: j['breaking'] == true,
      );

  Map<String, dynamic> toJson() =>
      {'type': type, 'scope': scope, 'text': text, 'pr': pr, 'breaking': breaking};

  /// feat, fix, perf, or other (commits made before the convention).
  final String type;
  final String text;
  final String scope;
  final int? pr;
  final bool breaking;
}

/// How a release's changes are grouped on screen, in this order.
enum ChangeKind { breaking, feature, fix, performance, other }

extension ChangeEntryKind on ChangeEntry {
  ChangeKind get kind => breaking
      ? ChangeKind.breaking
      : switch (type) {
          'feat' => ChangeKind.feature,
          'fix' => ChangeKind.fix,
          'perf' => ChangeKind.performance,
          _ => ChangeKind.other,
        };
}

class ReleaseNotes {
  const ReleaseNotes({required this.version, this.date = '', this.changes = const []});

  factory ReleaseNotes.fromJson(Map<String, dynamic> j) => ReleaseNotes(
        version: UpdateService.normalize('${j['version'] ?? ''}'),
        date: '${j['date'] ?? ''}',
        changes: [
          for (final c in (j['changes'] as List? ?? const []))
            if (c is Map<String, dynamic>) ChangeEntry.fromJson(c),
        ].where((c) => c.breaking || shownTypes.contains(c.type)).toList(),
      );

  /// What users read; docs:, chore:, ci:... commits are internal.
  static const shownTypes = {'feat', 'fix', 'perf', 'other'};

  Map<String, dynamic> toJson() =>
      {'version': version, 'date': date, 'changes': [for (final c in changes) c.toJson()]};

  final String version;

  /// yyyy-mm-dd
  final String date;
  final List<ChangeEntry> changes;

  /// Changes grouped by kind, in display order, without empty groups.
  List<(ChangeKind, List<ChangeEntry>)> get groups => [
        for (final k in ChangeKind.values)
          if (changes.any((c) => c.kind == k)) (k, [for (final c in changes) if (c.kind == k) c]),
      ];
}

/// Release history, newest first (the `changelog.json` attached to each
/// release, bundled in the app and served by SIP at /api/v1/changelog).
class Changelog {
  const Changelog(this.releases);

  static const empty = Changelog([]);

  factory Changelog.fromJson(Map<String, dynamic> j) {
    final list = [
      for (final r in (j['releases'] as List? ?? const []))
        if (r is Map<String, dynamic>) ReleaseNotes.fromJson(r),
    ]..sort((a, b) => UpdateService.compare(b.version, a.version));
    return Changelog(list);
  }

  /// Lenient: anything that is not a changelog gives [empty].
  static Changelog parse(String text) {
    try {
      final j = jsonDecode(text);
      return j is Map<String, dynamic> ? Changelog.fromJson(j) : empty;
    } on FormatException {
      return empty;
    }
  }

  final List<ReleaseNotes> releases;

  Map<String, dynamic> toJson() => {'releases': [for (final r in releases) r.toJson()]};

  bool get isEmpty => releases.isEmpty;

  /// Whether any release has something to tell.
  bool get hasChanges => releases.any((r) => r.changes.isNotEmpty);

  /// Releases newer than [after] (all when empty or not a version) up to and
  /// including [upTo] (no limit when empty).
  Changelog between(String after, [String upTo = '']) {
    bool isVersion(String v) => RegExp(r'^[vV]?\d+\.\d+\.\d+').hasMatch(v.trim());
    return Changelog([
      for (final r in releases)
        if ((!isVersion(after) || UpdateService.compare(r.version, after) > 0) &&
            (!isVersion(upTo) || UpdateService.compare(r.version, upTo) <= 0))
          r,
    ]);
  }

  /// [other]'s releases that this one lacks, merged in version order.
  Changelog merge(Changelog other) {
    final known = {for (final r in releases) r.version};
    return Changelog([...releases, for (final r in other.releases) if (!known.contains(r.version)) r]
      ..sort((a, b) => UpdateService.compare(b.version, a.version)));
  }
}
