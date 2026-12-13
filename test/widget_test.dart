import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sip_mobile/app.dart';
import 'package:sip_mobile/state/devices_model.dart';

import 'session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

void main() {
  testWidgets('empty device list invites to scan a QR label', (tester) async {
    final devices = DevicesModel(MemoryDeviceStore(), MemoryConfigStore());
    await devices.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: devices, child: const SipApp()));
    await tester.pumpAndSettle();
    expect(find.text('Controllers'), findsOneWidget);
    expect(find.text('Add controller'), findsOneWidget);
  });
}
