import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/update_model.dart';
import '../util.dart';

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
          if (r.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(r.notes.trim(), maxLines: 6, overflow: TextOverflow.ellipsis),
          ],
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
