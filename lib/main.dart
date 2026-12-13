import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/storage/config_store.dart';
import 'core/storage/device_store.dart';
import 'state/devices_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final devices = DevicesModel(DeviceStore(), ConfigStore())..load();
  runApp(ChangeNotifierProvider.value(value: devices, child: const SipApp()));
}
