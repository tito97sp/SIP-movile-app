import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/firmware_model.dart';
import '../../state/update_model.dart';
import '../util.dart';
import 'changelog_sheet.dart';

/// Top-right menu of the controllers screen: updates and app version.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final u = context.watch<UpdateModel>();
    return PopupMenuButton<String>(
      onSelected: (v) async {
        if (v == 'firmware') {
          await checkFirmware(context, context.read<FirmwareModel>());
        } else if (v == 'update') {
          await u.check();
          if (!context.mounted) return;
          switch (u.stage) {
            case UpdateStage.upToDate:
              final seen = u.latestSeen.isEmpty ? '-' : u.latestSeen;
              toast(context, '${l.upToDate(u.currentVersion)} · GitHub: $seen');
            case UpdateStage.failed:
              toast(context, '${l.updateCheckFailed}\n${u.error}');
            default:
              break; // the banner shows the new version
          }
        } else if (v == 'whatsnew') {
          await showChangelog(context,
              title: l.whatsNewApp, log: Future.value(u.changelog.between('', u.currentVersion)));
        } else {
          showAboutDialog(
            context: context,
            applicationName: l.appTitle,
            applicationVersion: u.currentVersion,
            applicationIcon: const Icon(Icons.water_drop, size: 40),
          );
        }
      },
      itemBuilder: (_) => [
        if (u.canSelfUpdate)
          PopupMenuItem(value: 'update', child: Text(l.checkUpdates)),
        PopupMenuItem(value: 'firmware', child: Text(l.checkPiUpdates)),
        PopupMenuItem(value: 'whatsnew', child: Text(l.whatsNew)),
        PopupMenuItem(value: 'about', child: Text(l.about)),
      ],
    );
  }
}
