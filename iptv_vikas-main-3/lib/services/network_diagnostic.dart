import 'dart:io';

import 'package:cast/cast.dart' as cast;

enum CastFailureType {
  none,
  controlPortBlocked,
  receiverHandshakeTimeout,
  receiverAppUnavailable,
  networkIsolation,
  tvNotResponding,
  mediaLoadFailed,
  unknown,
}

class CastFailureInfo {
  const CastFailureInfo({
    required this.type,
    required this.title,
    required this.message,
    required this.actionItems,
  });

  final CastFailureType type;
  final String title;
  final String message;
  final List<String> actionItems;
}

class NetworkDiagnosticResult {
  const NetworkDiagnosticResult({
    required this.host,
    required this.preferredHost,
    required this.port,
    required this.sameSubnet,
    required this.localAddresses,
    required this.testedPorts,
    required this.discoveryExtras,
    required this.primaryReachable,
    required this.secondaryHttpReachable,
    required this.candidateHosts,
    required this.addressFamilyMismatch,
  });

  final String host;
  final String preferredHost;
  final int port;
  final bool sameSubnet;
  final List<String> localAddresses;
  final Map<int, bool> testedPorts;
  final Map<String, dynamic> discoveryExtras;
  final bool primaryReachable;
  final bool secondaryHttpReachable;
  final List<String> candidateHosts;
  final bool addressFamilyMismatch;

  bool get port8008Open => testedPorts[8008] ?? false;
  bool get port8009Open => testedPorts[8009] ?? false;
  bool get port8010Open => testedPorts[8010] ?? false;
  bool get port8011Open => testedPorts[8011] ?? false;

  bool get controlReachable => testedPorts[port] ?? false || port8009Open;
  bool get informationalPortsBlocked => !port8010Open || !port8011Open;
  String _extractAddress(String entry) {
    final index = entry.indexOf(':');
    return index == -1 ? entry : entry.substring(index + 1);
  }

  List<String> get ipv4Addresses => localAddresses
      .map(_extractAddress)
      .where((value) => value.contains('.') && value.isNotEmpty)
      .toList(growable: false);
  List<String> get ipv6Addresses => localAddresses
      .map(_extractAddress)
      .where((value) => value.contains(':') && value.isNotEmpty)
      .toList(growable: false);
  String? get primaryLocalAddress =>
      ipv4Addresses.isNotEmpty ? ipv4Addresses.first : localAddresses.isNotEmpty
          ? localAddresses.first
          : null;
  bool get remoteUsesIpv4 => preferredHost.contains('.');
  bool get remoteUsesIpv6 => preferredHost.contains(':');
  bool get discoveredHostUsesIpv6 => host.contains(':');
  bool get discoveredHostUsesIpv4 => host.contains('.');
  bool get localHasIpv4 => ipv4Addresses.isNotEmpty;
  bool get localHasIpv6 => ipv6Addresses.isNotEmpty;
  bool get likelyNetworkIsolation => !sameSubnet || !controlReachable;
  String get subnetSummary =>
      sameSubnet ? 'Phone and TV look to be on the same subnet.' : 'Phone and TV do not appear to be on the same subnet.';
  String get addressFamilySummary {
    if (addressFamilyMismatch) {
      return 'TV is reachable over ${remoteUsesIpv6 ? "IPv6" : "IPv4"} while the phone is primarily using ${localHasIpv4 ? "IPv4" : "IPv6"}.';
    }
    return 'Phone and TV are using compatible IP families for Cast.';
  }
  List<String> get recommendedActions => <String>[
        'Connect the phone and TV to the same Wi-Fi network/SSID.',
        'Disable guest Wi-Fi, AP isolation, or client isolation on the router.',
        'Prefer the main 2.4 GHz Wi-Fi if 5 GHz roaming is unstable.',
        if (addressFamilyMismatch)
          'If the TV is stuck on IPv6 link-local, prefer IPv4 on the router or disable IPv6 temporarily.',
        'If possible, connect the TV to Ethernet and retry.',
      ];

  Map<String, dynamic> toMap() {
    return {
      'host': host,
      'preferredHost': preferredHost,
      'port': port,
      'sameSubnet': sameSubnet,
      'localAddresses': localAddresses,
      'testedPorts': testedPorts,
      'discoveryExtras': discoveryExtras,
      'primaryReachable': primaryReachable,
      'secondaryHttpReachable': secondaryHttpReachable,
      'primaryLocalAddress': primaryLocalAddress,
      'likelyNetworkIsolation': likelyNetworkIsolation,
      'candidateHosts': candidateHosts,
      'addressFamilyMismatch': addressFamilyMismatch,
    };
  }
}

class NetworkDiagnostic {
  static Future<NetworkDiagnosticResult> run(cast.CastDevice device) async {
    final host = device.host;
    final candidateHosts = await resolveCandidateHosts(device);
    final preferredHost = candidateHosts.isNotEmpty ? candidateHosts.first : host;
    final primaryPort = device.port;
    final testedPorts = <int, bool>{};
    final localAddresses = <String>[];
    var sameSubnet = false;
    var localHasIpv4 = false;
    var localHasIpv6 = false;

    Future<bool> probe(String targetHost, int targetPort) async {
      try {
        final socket = await Socket.connect(
          targetHost,
          targetPort,
          timeout: const Duration(seconds: 3),
        );
        socket.destroy();
        return true;
      } catch (_) {
        return false;
      }
    }

    testedPorts[primaryPort] = await probe(preferredHost, primaryPort);
    if (!testedPorts.containsKey(8008)) {
      testedPorts[8008] = await probe(preferredHost, 8008);
    }
    if (!testedPorts.containsKey(8009)) {
      testedPorts[8009] = await probe(preferredHost, 8009);
    }
    if (!testedPorts.containsKey(8010)) {
      testedPorts[8010] = await probe(preferredHost, 8010);
    }
    if (!testedPorts.containsKey(8011)) {
      testedPorts[8011] = await probe(preferredHost, 8011);
    }

    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.any,
      );
      for (final iface in interfaces) {
        for (final address in iface.addresses) {
          localAddresses.add('${iface.name}:${address.address}');
          if (address.type == InternetAddressType.IPv4) {
            localHasIpv4 = true;
          }
          if (address.type == InternetAddressType.IPv6) {
            localHasIpv6 = true;
          }
          if (candidateHosts.any((remoteHost) => _sameSubnet(address.address, remoteHost))) {
            sameSubnet = true;
          }
        }
      }
    } catch (_) {}

    final remoteUsesIpv6 = preferredHost.contains(':');
    final remoteUsesIpv4 = preferredHost.contains('.');
    final addressFamilyMismatch =
        (remoteUsesIpv6 && localHasIpv4 && !localHasIpv6) ||
            (remoteUsesIpv4 && localHasIpv6 && !localHasIpv4);

    return NetworkDiagnosticResult(
      host: host,
      preferredHost: preferredHost,
      port: primaryPort,
      sameSubnet: sameSubnet,
      localAddresses: localAddresses,
      testedPorts: testedPorts,
      discoveryExtras: Map<String, dynamic>.from(device.extras),
      primaryReachable: testedPorts[primaryPort] ?? false,
      secondaryHttpReachable: testedPorts[8008] ?? false,
      candidateHosts: candidateHosts,
      addressFamilyMismatch: addressFamilyMismatch,
    );
  }

  static Future<List<String>> resolveCandidateHosts(cast.CastDevice device) async {
    final orderedHosts = <String>[];
    final seen = <String>{};

    void addHost(String? value) {
      final normalized = _normalizeHost(value);
      if (normalized == null || !seen.add(normalized)) {
        return;
      }
      orderedHosts.add(normalized);
    }

    addHost(device.host);
    if (device.host.contains('%')) {
      addHost(device.host.split('%').first);
    }

    final lookupSeeds = <String>{
      _sanitizeServiceLookup(device.serviceName),
      '${_sanitizeServiceLookup(device.serviceName)}.local',
      _sanitizeFriendlyName(device.name),
      '${_sanitizeFriendlyName(device.name)}.local',
      ...device.extras.values.where(_looksLikeResolvableHost),
    }..removeWhere((value) => value.trim().isEmpty);

    for (final seed in lookupSeeds) {
      if (_looksLikeIp(seed)) {
        addHost(seed);
        continue;
      }

      try {
        final resolved = await InternetAddress.lookup(seed);
        for (final addr in resolved) {
          addHost(addr.address);
        }
      } catch (_) {}
    }

    final ipv4 = orderedHosts.where(_isIpv4Host).toList();
    final ipv6Global = orderedHosts
        .where((host) => _isIpv6Host(host) && !_isLinkLocalIpv6(host))
        .toList();
    final ipv6LinkLocal = orderedHosts
        .where((host) => _isIpv6Host(host) && _isLinkLocalIpv6(host))
        .toList();

    return <String>[
      ...ipv4,
      ...ipv6Global,
      ...ipv6LinkLocal,
    ];
  }

  static bool _sameSubnet(String local, String remote) {
    if (local.contains(':') || remote.contains(':')) {
      final localPrefix = local.split('%').first.split(':').take(4).join(':');
      final remotePrefix = remote.split('%').first.split(':').take(4).join(':');
      return localPrefix == remotePrefix;
    }

    final a = local.split('.');
    final b = remote.split('.');
    if (a.length != 4 || b.length != 4) {
      return false;
    }
    return a[0] == b[0] && a[1] == b[1] && a[2] == b[2];
  }

  static bool _looksLikeIp(String value) =>
      InternetAddress.tryParse(_stripZone(value.trim())) != null;

  static bool _looksLikeResolvableHost(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.contains('/')) {
      return false;
    }
    if (_looksLikeIp(trimmed)) {
      return true;
    }
    return RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9.-]*$').hasMatch(trimmed);
  }

  static bool _isIpv4Host(String value) =>
      InternetAddress.tryParse(_stripZone(value))?.type ==
      InternetAddressType.IPv4;

  static bool _isIpv6Host(String value) =>
      InternetAddress.tryParse(_stripZone(value))?.type ==
      InternetAddressType.IPv6;

  static bool _isLinkLocalIpv6(String host) =>
      _stripZone(host).toLowerCase().startsWith('fe80:');

  static String _stripZone(String value) =>
      value.contains('%') ? value.split('%').first : value;

  static String? _normalizeHost(String? value) {
    if (value == null) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static String _sanitizeServiceLookup(String serviceName) {
    final trimmed = serviceName.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed.replaceFirst(RegExp(r'\._googlecast\._tcp\.local$', caseSensitive: false), '');
  }

  static String _sanitizeFriendlyName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    return trimmed.replaceAll(RegExp(r'\s+'), '-');
  }

  static CastFailureInfo classify({
    required NetworkDiagnosticResult diagnostic,
    required String stage,
    required String rawError,
  }) {
    final lowerError = rawError.toLowerCase();
    final lowerStage = stage.toLowerCase();

    if (diagnostic.addressFamilyMismatch) {
      return const CastFailureInfo(
        type: CastFailureType.networkIsolation,
        title: 'IPv4 / IPv6 mismatch detected',
        message:
            'The TV is advertising Cast on IPv6 while the phone is primarily using IPv4, so the Cast session may close before media loads.',
        actionItems: [
          'Connect both devices to the same Wi-Fi band and same SSID',
          'Prefer IPv4 for the TV if the router exposes both IPv4 and IPv6',
          'Disable client isolation / AP isolation / guest Wi-Fi',
          'Disable IPv6 on the router temporarily if the TV stays on fe80:: only',
          'Use Ethernet for the TV if available',
        ],
      );
    }

    if (lowerError.contains('different subnets') ||
        lowerError.contains('client isolation') ||
        lowerError.contains('ap isolation') ||
        (!diagnostic.sameSubnet &&
            (lowerStage.contains('diagnostics') ||
                lowerStage.contains('session') ||
                lowerStage.contains('receiver')))) {
      return const CastFailureInfo(
        type: CastFailureType.networkIsolation,
        title: 'Network isolation detected',
        message:
            'The TV and phone appear to be on different subnets or client isolation is enabled.',
        actionItems: [
          'Connect both devices to the same Wi-Fi network and same SSID',
          'Disable AP isolation / client isolation / guest Wi-Fi',
          'Try the main 2.4 GHz Wi-Fi instead of guest or mesh-isolated bands',
          'Use Ethernet for the TV if available',
        ],
      );
    }

    if (lowerStage.contains('media') || lowerError.contains('load')) {
      return const CastFailureInfo(
        type: CastFailureType.mediaLoadFailed,
        title: 'Media load failed',
        message: 'The TV connected, but it could not load the stream.',
        actionItems: [
          'Try another stream format',
          'Verify URL headers like Referer and User-Agent',
          'Try TS or MP4 Xtream variants if HLS fails',
          'Test with YouTube to confirm TV Cast works',
        ],
      );
    }

    if (!diagnostic.controlReachable) {
      return const CastFailureInfo(
        type: CastFailureType.controlPortBlocked,
        title: 'Cast control port blocked',
        message:
            'TV was discovered, but Chromecast control port 8009 is not reachable.',
        actionItems: [
          'Make sure phone and TV are on the same Wi-Fi',
          'Disable AP isolation / client isolation on the router',
          'Check router firewall or IoT isolation rules',
          'Restart router and TV',
        ],
      );
    }

    if (!diagnostic.sameSubnet) {
      return const CastFailureInfo(
        type: CastFailureType.networkIsolation,
        title: 'Network isolation detected',
        message:
            'The TV and phone appear to be on different subnets or client isolation is enabled.',
        actionItems: [
          'Disable AP isolation / wireless isolation',
          'Do not use guest Wi-Fi',
          'Connect both devices to the same SSID',
          'Try the main 2.4 GHz Wi-Fi network',
          'Use Ethernet for the TV if available',
        ],
      );
    }

    if (lowerStage.contains('handshake') || lowerError.contains('handshake')) {
      return const CastFailureInfo(
        type: CastFailureType.receiverHandshakeTimeout,
        title: 'Receiver handshake timed out',
        message:
            'TV was discovered, but Chromecast did not complete the receiver handshake.',
        actionItems: [
          'Enable Chromecast built-in on the TV',
          'Restart the TV completely',
          'Test casting from YouTube',
        ],
      );
    }

    if (rawError.contains('LAUNCH_ERROR') || lowerError.contains('receiver app')) {
      return const CastFailureInfo(
        type: CastFailureType.receiverAppUnavailable,
        title: 'Receiver app not available',
        message:
            'Receiver app not installed or Chromecast built-in is disabled on the TV.',
        actionItems: [
          'Open TV Settings > Apps > Show system apps',
          'Enable Chromecast built-in / Google Cast',
          'Clear cache for Chromecast built-in',
          'Restart the TV',
        ],
      );
    }

    return const CastFailureInfo(
      type: CastFailureType.tvNotResponding,
      title: 'TV not responding',
      message: 'The TV was discovered but did not respond correctly to Cast commands.',
      actionItems: [
        'Restart the TV',
        'Restart the router',
        'Retest from YouTube',
      ],
    );
  }
}
