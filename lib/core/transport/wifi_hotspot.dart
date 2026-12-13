import 'dart:io';

import 'package:wifi_iot/wifi_iot.dart';

/// Joins the controller's own Wi-Fi hotspot and routes app traffic through it
/// (the hotspot has no internet, so Android would otherwise prefer mobile data).
class WifiHotspot {
  static Future<bool> join(String ssid, String password) async {
    if (!Platform.isAndroid || ssid.isEmpty) return true;
    final current = (await WiFiForIoTPlugin.getSSID())?.replaceAll('"', '');
    var ok = current == ssid;
    if (!ok) {
      ok = await WiFiForIoTPlugin.connect(
        ssid,
        password: password.isEmpty ? null : password,
        security: password.isEmpty ? NetworkSecurity.NONE : NetworkSecurity.WPA,
        joinOnce: true,
        withInternet: false,
        timeoutInSeconds: 30,
      );
    }
    if (ok) await WiFiForIoTPlugin.forceWifiUsage(true);
    return ok;
  }

  static Future<void> release() async {
    if (!Platform.isAndroid) return;
    await WiFiForIoTPlugin.forceWifiUsage(false);
  }
}
