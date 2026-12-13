import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/storage/config_store.dart';
import 'core/storage/device_store.dart';
import 'state/devices_model.dart';
import 'state/update_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final devices = DevicesModel(DeviceStore(), ConfigStore())..load();
  final updates = UpdateModel()..init();
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: devices),
      ChangeNotifierProvider.value(value: updates),
    ],
    child: const SipApp(),
  ));
}
