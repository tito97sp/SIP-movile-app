import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/update_model.dart';
import '../util.dart';
import 'changelog_sheet.dart';

/// "New version available" card with download progress.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<UpdateModel>();
    if (!u.showBanner) return const SizedBox.shrink();
    final l = context.l;
    final r = u.release!;
    final busy = u.stage == UpdateStage.downloading || u.stage == UpdateStage.installing;
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.system_update),
            const SizedBox(width: 12),
            Expanded(child: Text(l.updateAvailable(r.version), style: Theme.of(context).textTheme.titleMedium)),
          ]),
          const SizedBox(height: 12),
          if (u.stage == UpdateStage.downloading) ...[
            LinearProgressIndicator(value: u.progress / 100),
            const SizedBox(height: 4),
            Text(l.downloading('${u.progress}')),
          ] else if (u.stage == UpdateStage.installing)
            Text(l.installing)
          else if (u.stage == UpdateStage.failed)
            Text(l.updateFailed(u.error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (!busy)
            OverflowBar(alignment: MainAxisAlignment.end, children: [
              if (u.releaseChangelog.hasChanges || r.notes.trim().isNotEmpty)
                TextButton(
                  onPressed: () => showChangelog(context,
                      title: l.updateAvailable(r.version),
                      log: Future.value(u.releaseChangelog),
                      fallbackText: r.notes),
                  child: Text(l.seeChanges),
                ),
              TextButton(onPressed: u.dismiss, child: Text(l.later)),
              FilledButton.icon(
                onPressed: u.install,
                icon: const Icon(Icons.download),
                label: Text(l.updateNow),
              ),
            ]),
        ]),
      ),
    );
  }
}

/// Shows once, after the app was updated, what the new version(s) brought.
class WhatsNewGate extends StatefulWidget {
  const WhatsNewGate({super.key, required this.child});
  final Widget child;

  @override
  State<WhatsNewGate> createState() => _WhatsNewGateState();
}

class _WhatsNewGateState extends State<WhatsNewGate> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final u = context.watch<UpdateModel>();
    if (!_shown && u.whatsNew.hasChanges) {
      _shown = true;
      final l = context.l;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await showChangelog(context, title: l.whatsNewApp, log: Future.value(u.whatsNew), action: l.gotIt);
        await u.markWhatsNewSeen();
      });
    }
    return widget.child;
  }
}
