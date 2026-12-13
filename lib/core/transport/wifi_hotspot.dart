import 'dart:io';

import 'package:wifi_iot/wifi_iot.dart';

/// Joins the controller's own Wi-Fi hotspot.
///
/// * Android: WifiNetworkSpecifier (system "connect to device" dialog) and the
///   app's traffic is bound to that network, because it has no internet and
///   Android would otherwise prefer mobile data.
/// * iOS: NEHotspotConfiguration (system "join network?" alert). Needs the
///   Hotspot Configuration entitlement, only present in signed Release builds;
///   without it the join fails and the user joins from Settings instead.
class WifiHotspot {
  static Future<bool> join(String ssid, String password) async {
    if (ssid.isEmpty || !(Platform.isAndroid || Platform.isIOS)) return true;
    if (await _currentSsid() == ssid) {
      if (Platform.isAndroid) await WiFiForIoTPlugin.forceWifiUsage(true);
      return true;
    }
    bool ok;
    try {
      ok = await WiFiForIoTPlugin.connect(
        ssid,
        password: password.isEmpty ? null : password,
        security: password.isEmpty ? NetworkSecurity.NONE : NetworkSecurity.WPA,
        // Android: the network lives only while the app uses it.
        // iOS: keep it, otherwise iOS drops it as soon as the app is backgrounded.
        joinOnce: Platform.isAndroid,
        withInternet: false,
        timeoutInSeconds: 30,
      );
    } catch (_) {
      ok = false;
    }
    if (ok && Platform.isAndroid) await WiFiForIoTPlugin.forceWifiUsage(true);
    return ok;
  }

  static Future<String?> _currentSsid() async {
    try {
      return (await WiFiForIoTPlugin.getSSID())?.replaceAll('"', '');
    } catch (_) {
      return null;
    }
  }

  static Future<void> release() async {
    if (!Platform.isAndroid) return;
    await WiFiForIoTPlugin.forceWifiUsage(false);
  }
}
