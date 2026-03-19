import 'network_diagnostic.dart';

class TvGuidance {
  static String unionTv() {
    return '''
UnionTV / Android TV steps:
1. Restart the TV from full power-off, not standby.
2. Open Settings > Apps > Show system apps.
3. Find "Chromecast built-in" or "Google Cast".
4. Make sure it is enabled.
5. Clear cache if that option exists.
6. Reboot the TV and test casting from YouTube first.
''';
  }

  static String genericAndroidTv() {
    return '''
Android TV steps:
1. Open Settings > Apps > Show system apps.
2. Find "Chromecast built-in" or "Google Cast".
3. Ensure it is enabled and not force-stopped.
4. Clear cache if available.
5. Restart the TV fully.
6. Test with YouTube cast before testing your IPTV app.
''';
  }

  static String routerGuidance({
    required bool sameSubnet,
    required bool port8010Blocked,
    required bool port8011Blocked,
  }) {
    final blocked = <String>[
      if (port8010Blocked) '8010',
      if (port8011Blocked) '8011',
    ].join(', ');

    return '''
Router / Wi-Fi checks:
1. Disable AP isolation / client isolation / wireless isolation.
2. Disable guest Wi-Fi for both phone and TV.
3. Allow device-to-device LAN traffic on the same SSID.
4. Keep multicast / mDNS enabled.
${sameSubnet ? '5. Devices are already on the same subnet, so focus on firewall/isolation rules.' : '5. Put both devices on the same subnet and same SSID.'}
${blocked.isEmpty ? '' : '6. Ports $blocked are blocked. These are not always fatal for Cast, but strongly suggest firewall or isolation rules on the network.'}
''';
  }

  static String ethernetFallback() {
    return '''
Ethernet fallback:
1. If the TV has Ethernet, connect the TV directly to the router.
2. Keep the phone on the main Wi-Fi, not guest Wi-Fi.
3. Reboot the TV after switching to Ethernet.
4. Test YouTube cast first, then retry your app.
''';
  }

  static String issueMessage(CastFailureType type) {
    switch (type) {
      case CastFailureType.controlPortBlocked:
        return 'Ports 8009/receiver control blocked - check router firewall or isolation settings.';
      case CastFailureType.receiverAppUnavailable:
        return 'Receiver app not installed - enable Chromecast built-in on TV.';
      case CastFailureType.networkIsolation:
        return 'Network isolation - disable AP isolation on router.';
      case CastFailureType.receiverHandshakeTimeout:
        return 'TV discovered, but Chromecast did not complete the receiver handshake.';
      case CastFailureType.tvNotResponding:
        return 'TV not responding - restart TV.';
      case CastFailureType.mediaLoadFailed:
        return 'TV connected but media load failed.';
      case CastFailureType.unknown:
      case CastFailureType.none:
        return 'Unknown Cast issue.';
    }
  }

  static List<String> quickMessages({
    required bool port8010Blocked,
    required bool port8011Blocked,
    required bool sameSubnet,
  }) {
    return [
      if (port8010Blocked || port8011Blocked)
        'Ports 8010/8011 blocked - check router firewall',
      if (!sameSubnet) 'Network isolation - disable AP isolation on router',
      'Receiver app not installed - enable Chromecast built-in on TV',
      'TV not responding - restart TV',
    ];
  }
}
