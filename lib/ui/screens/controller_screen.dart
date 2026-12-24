import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/demo/demo_sip.dart';
import '../../core/model/device_profile.dart';
import '../../core/storage/config_store.dart';
import '../../core/transport/transport.dart';
import '../../state/active_sessions.dart';
import '../../state/controller_session.dart';
import '../../state/devices_model.dart';
import '../tabs/log_tab.dart';
import '../tabs/programs_tab.dart';
import '../tabs/run_once_tab.dart';
import '../tabs/settings_tab.dart';
import '../tabs/status_tab.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/package_card.dart';

class ControllerScreen extends StatefulWidget {
  const ControllerScreen({super.key, required this.profile, required this.kind, this.transportFactory});

  final DeviceProfile profile;
  final TransportKind kind;

  /// Tests and demos only: replaces the real Wi-Fi/BLE transport.
  final SipTransport Function()? transportFactory;

  /// Opens a simulated controller (demo mode): no hardware, nothing saved.
  static Route<void> demoRoute(String name) => MaterialPageRoute(
        builder: (_) => ControllerScreen(
          profile: DeviceProfile(key: ControllerSession.demoKey, name: name),
          kind: TransportKind.wifi,
          transportFactory: DemoSip.new,
        ),
      );

  @override
  State<ControllerScreen> createState() => _ControllerScreenState();
}

class _ControllerScreenState extends State<ControllerScreen> {
  late final ActiveSessions _sessions;
  late final ControllerSession _session;

  @override
  void initState() {
    super.initState();
    final devices = context.read<DevicesModel>();
    _sessions = context.read<ActiveSessions>();
    _session = _sessions.attach(
      widget.profile.key,
      () => ControllerSession(
        profile: widget.profile,
        kind: widget.kind,
        devices: devices,
        configs: devices.configs,
        transportFactory: widget.transportFactory,
      ),
    );
  }

  @override
  void dispose() {
    _sessions.detach(_session);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider.value(value: _session, child: const _ControllerView());
}

class _ControllerView extends StatefulWidget {
  const _ControllerView();

  @override
  State<_ControllerView> createState() => _ControllerViewState();
}

class _ControllerViewState extends State<_ControllerView> {
  int _tab = 0;
  bool _clockToastShown = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = context.watch<ControllerSession>();
    final linkIcon = s.kind == TransportKind.wifi ? Icons.wifi : Icons.bluetooth_connected;
    final fixed = s.clockCorrected;
    if (fixed != null && !_clockToastShown) {
      _clockToastShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) toast(context, l.clockSynced(driftText(fixed)));
      });
    }

    // An update reconnects by itself: the tabs stay, with the last known data.
    final showTabs = s.updating || s.state == SessionState.connected || s.state == SessionState.disconnected;
    Widget body;
    switch (s.state) {
      case SessionState.connecting when !showTabs:
        body = _Connecting(session: s);
      case SessionState.failed when !showTabs:
        body = _Failed(session: s);
      default:
        body = Column(children: [
          if (s.isDemo) const _DemoStrip(),
          if (s.updating && _tab != 0) _UpdateStrip(session: s, onTap: () => setState(() => _tab = 0)),
          if (s.state == SessionState.disconnected && !s.updating)
            MaterialBanner(
              content: Text(l.disconnected),
              leading: const Icon(Icons.link_off),
              actions: [TextButton(onPressed: s.connect, child: Text(l.reconnect))],
            ),
          if (!s.hasBridge && _tab == 4)
            MaterialBanner(content: Text(l.noBridgeWarning), actions: const [SizedBox.shrink()]),
          Expanded(
            child: IndexedStack(index: _tab, children: const [
              StatusTab(),
              ProgramsTab(),
              RunOnceTab(),
              LogTab(),
              SettingsTab(),
            ]),
          ),
        ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.profile.name),
        actions: [
          if (s.busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _LinkPill(
                icon: s.state == SessionState.connected ? linkIcon : Icons.link_off,
                ok: s.state == SessionState.connected),
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: showTabs
          ? FloatingTabBar(
              index: _tab,
              onSelected: (i) => setState(() => _tab = i),
              items: [
                (Icons.water_drop_outlined, Icons.water_drop_rounded, l.tabStatus),
                (Icons.calendar_month_outlined, Icons.calendar_month_rounded, l.tabPrograms),
                (Icons.play_circle_outline_rounded, Icons.play_circle_rounded, l.tabRunOnce),
                (Icons.history_rounded, Icons.history_rounded, l.tabLog),
                (Icons.settings_outlined, Icons.settings_rounded, l.tabSettings),
              ],
            )
          : null,
    );
  }
}

/// Permanent reminder that nothing here touches a real controller.
class _DemoStrip extends StatelessWidget {
  const _DemoStrip();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: c.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(children: [
        Icon(Icons.science_outlined, size: 18, color: c.onTertiaryContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Text(context.l.demoBanner,
              style: TextStyle(color: c.onTertiaryContainer, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

/// Update progress while another tab than Status is open.
class _UpdateStrip extends StatelessWidget {
  const _UpdateStrip({required this.session, required this.onTap});
  final ControllerSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: UpdateProgress(session: session),
      ),
    );
  }
}

class _Connecting extends StatelessWidget {
  const _Connecting({required this.session});
  final ControllerSession session;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final p = session.profile;
    final text = session.kind == TransportKind.wifi
        ? (p.ssid.isEmpty ? l.connecting : l.connectingWifi(p.ssid))
        : l.connectingBle(p.bleName);
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 24),
        Text(text, textAlign: TextAlign.center),
      ]),
    );
  }
}

class _Failed extends StatefulWidget {
  const _Failed({required this.session});
  final ControllerSession session;

  @override
  State<_Failed> createState() => _FailedState();
}

class _FailedState extends State<_Failed> {
  final _pw = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final s = widget.session;
    return FutureBuilder(
      future: s.configs.load(s.profile.key),
      builder: (context, snap) => ListView(padding: const EdgeInsets.all(24), children: [
        Icon(Icons.cloud_off, size: 64, color: Theme.of(context).colorScheme.error),
        const SizedBox(height: 16),
        Text(l.connectionFailed, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(errorText(l, s.error), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        if (s.needsPassphrase) ...[
          TextField(
            controller: _pw,
            obscureText: true,
            decoration: InputDecoration(labelText: l.enterPassphrase, border: const OutlineInputBorder()),
            onSubmitted: s.setPassphrase,
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => s.setPassphrase(_pw.text), child: Text(l.ok)),
        ] else
          FilledButton.icon(onPressed: s.connect, icon: const Icon(Icons.refresh), label: Text(l.retry)),
        if (snap.data != null) ...[
          const SizedBox(height: 32),
          _OfflineCopy(snapshotDate: snap.data!.raw['cached_at'] as String?, onExport: () async {
            final f = await ConfigStore().exportFile(snap.data!);
            if (context.mounted) await shareFile(context, f);
          }),
        ],
      ]),
    );
  }
}

/// Even without a connection, the last configuration copy can be exported.
class _OfflineCopy extends StatelessWidget {
  const _OfflineCopy({required this.snapshotDate, required this.onExport});
  final String? snapshotDate;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.save_alt),
        title: Text(l.exportConfig),
        subtitle: Text(l.lastBackup((snapshotDate ?? '').replaceFirst('T', ' ').split('.').first)),
        onTap: onExport,
      ),
    );
  }
}

/// Small status pill in the app bar: link type, green when connected.
class _LinkPill extends StatelessWidget {
  const _LinkPill({required this.icon, required this.ok});
  final IconData icon;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    final c = ok ? p.accent : p.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: ok ? p.accentSoft : p.dangerSoft, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Icon(icon, size: 16, color: c),
      ]),
    );
  }
}
