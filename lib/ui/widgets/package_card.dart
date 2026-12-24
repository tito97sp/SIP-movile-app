import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/transport/transport.dart';
import '../../core/update/changelog.dart';
import '../../l10n/app_localizations.dart';
import '../../state/controller_session.dart';
import '../../state/firmware_model.dart';
import '../theme.dart';
import '../util.dart';
import 'changelog_sheet.dart';

/// Offers the SIP version stored on the phone when the controller runs an
/// older one, and shows the upload / install / restart progress.
class PackageCard extends StatelessWidget {
  const PackageCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final fw = context.watch<FirmwareModel?>();
    final p = SipColors.of(context);
    final b = s.bridge;
    final pkg = fw?.package;
    final stage = s.packageStage;
    final offer = stage == PackageStage.idle &&
        !s.isDemo &&
        b != null &&
        b.canInstallPackage &&
        pkg != null &&
        fw!.isNewerThan(b.firmware);
    if (stage == PackageStage.idle && !offer) return const SizedBox.shrink();

    final failed = stage == PackageStage.failed;
    final done = stage == PackageStage.done;
    final (String title, String? detail) = switch (stage) {
      PackageStage.idle => (
          l.piUpdateAvailable(pkg!.version),
          '${l.piUpdateCurrent(b!.firmware)}${s.kind == TransportKind.ble ? ' ${l.piUpdateBleHint}' : ''}',
        ),
      PackageStage.uploading ||
      PackageStage.installing ||
      PackageStage.restarting => (l.piUpdateAvailable(s.packageVersion), _progressText(l, s)),
      PackageStage.done => (l.piUpdated(s.bridge?.firmware ?? s.packageVersion), null),
      PackageStage.failed => (l.piUpdateFailed(s.packageError), null),
    };

    Future<void> install() async {
      final v = pkg ?? fw?.package;
      if (v == null) return;
      if (!await confirm(context, l.piUpdateConfirm(v.version), action: l.piUpdateNow)) return;
      await s.installPackage(v);
    }

    void changes() {
      if (done) {
        final now = s.bridge?.firmware ?? s.packageVersion;
        showChangelog(context,
            title: l.whatsNewPi,
            log: s.changelog(s.packageFrom, now, fallback: fw?.changelog ?? Changelog.empty),
            fallbackText: fw?.package?.version == now ? fw!.package!.notes : '');
      } else {
        showChangelog(context,
            title: l.piUpdateAvailable(pkg!.version),
            log: Future.value((fw?.changelog ?? Changelog.empty).between(b!.firmware, pkg.version)),
            fallbackText: pkg.notes);
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: failed ? p.dangerSoft : p.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: p.softShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconBadge(
            icon: done
                ? Icons.check_rounded
                : failed
                ? Icons.error_outline_rounded
                : Icons.system_update_alt_rounded,
            bg: failed ? p.danger.withValues(alpha: .14) : p.accentSoft,
            fg: failed ? p.danger : p.accent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: failed ? p.danger : p.ink)),
              if (detail != null) ...[
                const SizedBox(height: 3),
                Text(detail, style: TextStyle(fontSize: 13.5, color: p.ink2, height: 1.3)),
              ],
            ]),
          ),
          if (done || failed)
            IconButton(
              onPressed: s.dismissPackageResult,
              icon: Icon(Icons.close_rounded, color: p.ink2),
              visualDensity: VisualDensity.compact,
            ),
        ]),
        if (s.updating) ...[
          const SizedBox(height: 14),
          _ProgressBar(session: s),
          if (stage == PackageStage.uploading) ...[
            const SizedBox(height: 10),
            Text(l.piKeepUsing, style: TextStyle(fontSize: 13, color: p.ink2, height: 1.3)),
          ],
        ],
        if (offer || failed || done) ...[
          const SizedBox(height: 12),
          OverflowBar(alignment: MainAxisAlignment.end, spacing: 4, children: [
            if (offer || done) TextButton(onPressed: changes, child: Text(done ? l.whatsNew : l.seeChanges)),
            if (offer || failed)
              FilledButton.icon(
                onPressed: s.busy ? null : install,
                icon: Icon(failed ? Icons.refresh_rounded : Icons.download_rounded, size: 18),
                label: Text(failed ? l.retry : l.piUpdateNow),
              ),
          ]),
        ],
      ]),
    );
  }
}

String _progressText(AppLocalizations l, ControllerSession s) => switch (s.packageStage) {
      PackageStage.uploading => l.piUploading('${(s.packageProgress * 100).round()}'),
      PackageStage.installing => l.piInstalling,
      _ => l.piRestarting(s.packageVersion),
    };

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.session});
  final ControllerSession session;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: session.packageStage == PackageStage.uploading ? session.packageProgress : null,
        minHeight: 6,
        color: p.accent,
        backgroundColor: p.accentSoft,
      ),
    );
  }
}

/// One line and a bar with the progress of a running update.
class UpdateProgress extends StatelessWidget {
  const UpdateProgress({super.key, required this.session});
  final ControllerSession session;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_progressText(context.l, session),
            style: TextStyle(fontSize: 13.5, color: SipColors.of(context).ink2, height: 1.3)),
        const SizedBox(height: 8),
        _ProgressBar(session: session),
      ]);
}
