import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sip_mobile/app.dart';
import 'package:sip_mobile/state/devices_model.dart';
import 'package:sip_mobile/state/update_model.dart';

import 'session_test.dart' show MemoryConfigStore, MemoryDeviceStore;

void main() {
  testWidgets('empty device list invites to scan a QR label', (tester) async {
    final devices = DevicesModel(MemoryDeviceStore(), MemoryConfigStore());
    await devices.load();
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: devices),
      ChangeNotifierProvider(create: (_) => UpdateModel(supported: false)),
    ], child: const SipApp()));
    await tester.pumpAndSettle();
    expect(find.text('Controllers'), findsOneWidget);
    expect(find.text('Add controller'), findsOneWidget);
  });

  testWidgets('demo mode opens a simulated controller without saving it', (tester) async {
    // Phone-sized screen, so the station list below the status cards is built.
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final store = MemoryDeviceStore();
    final devices = DevicesModel(store, MemoryConfigStore());
    await devices.load();
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: devices),
      ChangeNotifierProvider(create: (_) => UpdateModel(supported: false)),
    ], child: const SipApp()));
    await tester.pump();
    await tester.tap(find.text('Try demo mode'));
    // The simulator answers each request after a short latency.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.textContaining('DEMO MODE'), findsOneWidget);
    // The demo shows a few controller notices first.
    expect(find.text('Power cut'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Goteo olivos'), findsOneWidget);
    await tester.tap(find.text('Programs').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Riego mañana'), findsOneWidget);
    // The calendar shows a day of waterings and moves between days.
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.tap(find.text('Calendar'));
    await settle();
    await tester.tap(find.byTooltip('Previous day'));
    await settle();
    expect(find.text('Watered'), findsOneWidget);
    expect(find.text('Planned'), findsNothing);
    await tester.tap(find.text('Huerta'));
    await settle();
    expect(find.text('06:45 – 07:00'), findsOneWidget);
    await tester.tapAt(const Offset(200, 100));
    await settle();
    // "Invernadero" runs every other day: one of the next two has it.
    await tester.tap(find.text('Today'));
    await settle();
    await tester.tap(find.byTooltip('Next day'));
    await settle();
    if (find.text('Planned').evaluate().isEmpty) {
      await tester.tap(find.byTooltip('Next day'));
      await settle();
    }
    expect(find.text('Planned'), findsOneWidget);
    expect(find.text('Watered'), findsNothing);
    expect(store.saved, isEmpty);
    // Leave the screen so the session (and its polling timer) is disposed.
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));
  });
}
