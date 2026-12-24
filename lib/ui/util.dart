import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api/sip_api.dart';
import '../core/transport/transport.dart';
import '../l10n/app_localizations.dart';
import '../state/controller_session.dart';
import '../state/firmware_model.dart';

extension L10nX on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

/// Human readable message for any error thrown by transports or the API.
String errorText(AppLocalizations l, Object? e) {
  if (e is SipAuthException) return l.errAuth;
  if (e is TransportException) {
    return switch (e.error) {
      TransportError.unreachable => l.errUnreachable,
      TransportError.timeout => l.errTimeout,
      TransportError.bluetoothOff => l.errBluetoothOff,
      TransportError.deviceNotFound => l.errDeviceNotFound,
      TransportError.badPin => l.errBadPin,
      TransportError.pinLocked => l.errPinLocked,
      TransportError.protocol => l.errProtocol(e.detail),
      TransportError.permissionDenied => l.errPermission,
      TransportError.wifiNotJoined => l.errJoinWifi(e.detail),
    };
  }
  if (e is ControllerRestartingException) return l.errRestarting;
  if (e is SipApiException) return l.errGeneric(e.message);
  return l.errGeneric('$e');
}

/// 0-1439 minutes → "06:30".
String hhmm(int minutes) {
  final m = minutes % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

/// Seconds → "1:05:03" / "5:03".
String clock(int seconds) {
  final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60, s = seconds % 60;
  final mm = m.toString().padLeft(h > 0 ? 2 : 1, '0'), ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

/// Duration → "2 h 15 min" style short text.
String shortDuration(Duration d) {
  if (d.inHours >= 1) return '${d.inHours} h ${d.inMinutes % 60} min';
  return '${d.inMinutes} min';
}

Future<bool> confirm(BuildContext context, String message, {String? action, bool danger = false}) async {
  final l = context.l;
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error) : null,
          onPressed: () => Navigator.pop(c, true),
          child: Text(action ?? l.ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// "+3 h 12 min", "-45 s": how far off a clock was (positive = it was behind).
String driftText(Duration d) {
  final sign = d.isNegative ? '-' : '+';
  final a = d.abs();
  final parts = <String>[
    if (a.inDays > 0) '${a.inDays} d',
    if (a.inHours % 24 > 0) '${a.inHours % 24} h',
    if (a.inDays == 0 && a.inMinutes % 60 > 0) '${a.inMinutes % 60} min',
    if (a.inHours == 0 && a.inSeconds % 60 > 0) '${a.inSeconds % 60} s',
  ];
  return '$sign${parts.isEmpty ? '0 s' : parts.join(' ')}';
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Runs [action]; shows its error as a snackbar. Returns true on success.
Future<bool> guarded(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null && context.mounted) toast(context, success);
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errorText(context.l, e));
    return false;
  }
}

/// Integer input dialog.
Future<int?> askNumber(BuildContext context, String title, {int initial = 0, int min = 0, int max = 9999}) async {
  final ctrl = TextEditingController(text: '$initial');
  final l = context.l;
  return showDialog<int>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            final v = int.tryParse(ctrl.text.trim());
            if (v != null && v >= min && v <= max) Navigator.pop(c, v);
          },
          child: Text(l.ok),
        ),
      ],
    ),
  );
}

/// Opens the system share sheet for a file (save to Drive/Files, WhatsApp...).
Future<void> shareFile(BuildContext context, File file) async {
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
}

/// Looks for a newer SIP release for the controllers and downloads it.
Future<void> checkFirmware(BuildContext context, FirmwareModel fw) async {
  final l = context.l;
  final before = fw.package?.version;
  await fw.check();
  if (!context.mounted) return;
  final now = fw.package?.version;
  if (fw.stage == FirmwareStage.failed) {
    toast(context, l.updateCheckFailed);
  } else if (now == null) {
    toast(context, l.piPackageNone);
  } else if (now == before) {
    toast(context, l.piUpToDate(now));
  } else {
    toast(context, l.piPackageStored(now));
  }
}
