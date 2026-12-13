import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/update_model.dart';
import '../util.dart';

/// Top-right menu of the controllers screen: updates and app version.
class AppMenu extends StatelessWidget {
  const AppMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final u = context.watch<UpdateModel>();
    return PopupMenuButton<String>(
      onSelected: (v) async {
        if (v == 'update') {
          await u.check();
          if (!context.mounted) return;
          switch (u.stage) {
            case UpdateStage.upToDate:
              toast(context, l.upToDate(u.currentVersion));
            case UpdateStage.failed:
              toast(context, l.updateCheckFailed);
            default:
              break; // the banner shows the new version
          }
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
        PopupMenuItem(value: 'about', child: Text(l.about)),
      ],
    );
  }
}
