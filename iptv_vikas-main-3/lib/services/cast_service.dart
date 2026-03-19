import 'dart:async';
import 'dart:io';
import '../services/iptv_proxy_service.dart';

import 'package:android_intent_plus/android_intent.dart';
import 'package:cast/cast.dart' as cast;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/cast_dialog.dart';
import 'network_diagnostic.dart';
import 'tv_guidance.dart';

class _StreamProbeResult {
  const _StreamProbeResult({
    required this.originalUrl,
    required this.finalUrl,
    required this.contentType,
    required this.statusCode,
    required this.worksWithHeaders,
    required this.worksWithoutHeaders,
    required this.requiresHeaders,
  });

  final String originalUrl;
  final String? finalUrl;
  final String? contentType;
  final int? statusCode;
  final bool worksWithHeaders;
  final bool worksWithoutHeaders;
  final bool requiresHeaders;

  Map<String, dynamic> toMap() => {
        'originalUrl': originalUrl,
        'finalUrl': finalUrl,
        'contentType': contentType,
        'statusCode': statusCode,
        'worksWithHeaders': worksWithHeaders,
        'worksWithoutHeaders': worksWithoutHeaders,
        'requiresHeaders': requiresHeaders,
      };
}

class CastService extends GetxService {
  static CastService get to => Get.find<CastService>();

  String? _pendingMediaUrl;
  String? _pendingMediaTitle;
  String? _pendingMediaThumbnail;
  String? _pendingReferrer;
  String? _pendingUserAgent;

  // Pre-computed proxy URL and candidates (set during setPendingMedia)
  String? _precomputedProxyUrl;
  List<_CastCandidate> _precomputedCandidates = const <_CastCandidate>[];

  final isDiscovering = false.obs;
  final isConnecting = false.obs;
  final isCasting = false.obs;
  final connectionError = ''.obs;
  final castStatus = 'Idle'.obs;
  final castingDeviceName = ''.obs;
  final castingType = ''.obs;
  final remotePlayerState = 'IDLE'.obs;
  final discoveredDevices = <cast.CastDevice>[].obs;
  final debugLogs = <String>[].obs;

  static const Duration _discoveryTimeout = Duration(seconds: 15);
  static const Duration _connectTimeout = Duration(seconds: 30);
  static const Duration _receiverHandshakeTimeout = Duration(seconds: 30);
  static const Duration _loadWatchdogTimeout = Duration(seconds: 15);

  static const List<int> _retryDelays = <int>[2, 4, 8];
  static const List<String> _receiverAppIds = <String>[
    'CC1AD845',
    '4F0C8F8A',
  ];

  cast.CastSession? _currentSession;
  StreamSubscription<cast.CastSessionState>? _stateSub;
  StreamSubscription<Map<String, dynamic>>? _messageSub;
  Timer? _connectTimer;
  Timer? _handshakeTimer;
  Timer? _loadTimer;

  cast.CastDevice? _lastDevice;
  NetworkDiagnosticResult? _lastDiagnostic;
  CastFailureInfo? _lastFailure;

  List<_CastCandidate> _mediaCandidates = const <_CastCandidate>[];
  int _mediaCandidateIndex = 0;
  int _mediaSessionId = 0;
  int _connectAttemptToken = 0;
  int _activeAppIdIndex = 0;
  String _stage = 'idle';
  bool _loadInFlight = false;
  bool _showErrorFeedbackForCurrentAttempt = true;
  bool _isAdvancingMediaCandidate = false;

  // Tracks whether _loadCurrentMedia was already triggered this connection
  bool _mediaLoadTriggered = false;

  NetworkDiagnosticResult? get lastDiagnostic => _lastDiagnostic;
  CastFailureInfo? get lastFailure => _lastFailure;
  cast.CastDevice? get lastDevice => _lastDevice;

  // ─── PUBLIC API ──────────────────────────────────────────────────────────────

  /// Call this BEFORE opening the device dialog.
  /// Starts the proxy and probes the stream in the background so that
  /// by the time the user picks a device, everything is ready.
  void setPendingMedia({
    required String url,
    String? title,
    String? thumbnailUrl,
    String? referrer,
    String? userAgent,
  }) {
    _pendingMediaUrl = url;
    _pendingMediaTitle = title;
    _pendingMediaThumbnail = thumbnailUrl;
    _pendingReferrer = referrer;
    _pendingUserAgent = userAgent;

    // Reset pre-computed state
    _precomputedProxyUrl = null;
    _precomputedCandidates = const <_CastCandidate>[];

    _log('Pending media set', {
      'url': url,
      'title': title,
      'thumbnailUrl': thumbnailUrl,
      'referrer': referrer,
      'userAgent': userAgent,
      'isXtream': _isXtreamUrl(url),
    });

    // Kick off proxy + probe in the background (fire and forget)
    unawaited(_precomputeMedia(
      url: url,
      referrer: referrer,
      userAgent: userAgent,
    ));
  }

  /// Pre-starts proxy and probes the stream so connect is instant.
  Future<void> _precomputeMedia({
    required String url,
    String? referrer,
    String? userAgent,
  }) async {
    try {
      _log('Pre-computing media (probe + proxy start)');

      final probe =
          await _probeStream(url, referrer: referrer, userAgent: userAgent);
      _log('Pre-probe result', probe.toMap());

      final isXtream = _isXtreamUrl(url);
      final mustProxy = _isLiveXtreamUrl(url) ||
          _isHlsLikeUrl(url, probe.contentType) ||
          probe.requiresHeaders;
      _log('Pre-compute strategy', {
        'url': url,
        'isXtream': isXtream,
        'mustProxy': mustProxy,
        'requiresHeaders': probe.requiresHeaders,
        'probeContentType': probe.contentType,
      });

      // ── KEY CHANGE: skip proxy if stream works without headers ──
      // MP4 or non-HLS without headers → direct URL
      final proxyUrl = await IPTVProxyService.startProxy(
        url,
        referrer: referrer,
        userAgent: userAgent,
      );

      _precomputedProxyUrl = proxyUrl;
      var candidates = _buildMediaCandidatesFromProbe(
        originalUrl: url,
        effectiveUrl: proxyUrl,
        probeContentType: probe.contentType,
      );

      candidates = await _augmentXtreamProxyFallbackCandidates(
        candidates,
        originalUrl: url,
        referrer: referrer,
        userAgent: userAgent,
      );
      _precomputedCandidates = candidates;

      _log('Pre-compute done', {
        'proxyUrl': proxyUrl,
        'candidates': _precomputedCandidates.map((c) => c.label).toList(),
      });
    } catch (e) {
      _log('Pre-compute failed (non-fatal)', {'error': e.toString()});
    }
  }

  Future<List<_CastCandidate>> _augmentXtreamProxyFallbackCandidates(
    List<_CastCandidate> candidates, {
    required String originalUrl,
    String? referrer,
    String? userAgent,
  }) async {
    // Keep live Xtream casting on the proxy HLS path. The extra TS/MP4
    // fallbacks were causing repeated LOAD_FAILED churn without improving TV playback.
    return candidates;
  }

  Future<_StreamProbeResult> _probeStream(
    String url, {
    String? referrer,
    String? userAgent,
  }) async {
    HttpClient? client;

    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final probeOrigin = Uri.tryParse(referrer ?? url);

      Future<HttpClientResponse> issueRequest(
        String method, {
        bool withHeaders = true,
      }) async {
        final request = await client!.openUrl(method, Uri.parse(url));
        request.followRedirects = true;
        request.maxRedirects = 5;

        if (withHeaders) {
          if (referrer != null && referrer.isNotEmpty) {
            request.headers.set(HttpHeaders.refererHeader, referrer);
          }
          if (userAgent != null && userAgent.isNotEmpty) {
            request.headers.set(HttpHeaders.userAgentHeader, userAgent);
          }
          if (probeOrigin != null &&
              probeOrigin.hasScheme &&
              probeOrigin.host.isNotEmpty) {
            final includePort = probeOrigin.hasPort &&
                probeOrigin.port != 80 &&
                probeOrigin.port != 443;
            request.headers.set(
              'Origin',
              '${probeOrigin.scheme}://${probeOrigin.host}${includePort ? ':${probeOrigin.port}' : ''}',
            );
          }
        }

        request.headers.set(HttpHeaders.acceptHeader, '*/*');
        request.headers.set(HttpHeaders.acceptLanguageHeader, 'en-US,en;q=0.9');
        request.headers.set(HttpHeaders.connectionHeader, 'keep-alive');
        return request.close().timeout(const Duration(seconds: 8));
      }

      HttpClientResponse withHeadersResponse;
      try {
        withHeadersResponse = await issueRequest('HEAD');
      } catch (_) {
        withHeadersResponse = await issueRequest('GET');
      }

      final finalUrl = withHeadersResponse.redirects.isNotEmpty
          ? withHeadersResponse.redirects.last.location.toString()
          : url;

      final contentType = withHeadersResponse.headers.contentType?.mimeType;
      final statusCode = withHeadersResponse.statusCode;

      bool worksWithoutHeaders = false;
      int? withoutHeadersStatusCode;
      try {
        HttpClientResponse withoutHeadersResponse;
        try {
          withoutHeadersResponse =
              await issueRequest('HEAD', withHeaders: false);
        } catch (_) {
          withoutHeadersResponse =
              await issueRequest('GET', withHeaders: false);
        }
        withoutHeadersStatusCode = withoutHeadersResponse.statusCode;
        worksWithoutHeaders =
            withoutHeadersStatusCode >= 200 && withoutHeadersStatusCode < 400;
      } catch (_) {
        worksWithoutHeaders = false;
      }

      final worksWithHeaders = statusCode >= 200 && statusCode < 400;

      _log('Stream probe status', {
        'url': url,
        'statusWithHeaders': statusCode,
        'statusWithoutHeaders': withoutHeadersStatusCode,
        'contentType': contentType,
        'requiresHeaders': worksWithHeaders && !worksWithoutHeaders,
      });

      if (statusCode == 401 ||
          statusCode == 403 ||
          withoutHeadersStatusCode == 401 ||
          withoutHeadersStatusCode == 403) {
        _log('Protected stream probe detected', {
          'url': url,
          'statusWithHeaders': statusCode,
          'statusWithoutHeaders': withoutHeadersStatusCode,
          'referrer': referrer,
          'userAgent': userAgent,
        });
      }

      return _StreamProbeResult(
        originalUrl: url,
        finalUrl: finalUrl,
        contentType: contentType,
        statusCode: statusCode,
        worksWithHeaders: worksWithHeaders,
        worksWithoutHeaders: worksWithoutHeaders,
        requiresHeaders: worksWithHeaders && !worksWithoutHeaders,
      );
    } catch (e) {
      _log('Stream probe failed', {'url': url, 'error': e.toString()});
      return _StreamProbeResult(
        originalUrl: url,
        finalUrl: url,
        contentType: null,
        statusCode: null,
        worksWithHeaders: false,
        worksWithoutHeaders: false,
        requiresHeaders: false,
      );
    } finally {
      client?.close(force: true);
    }
  }

  List<_CastCandidate> _buildMediaCandidatesFromProbe({
    required String originalUrl,
    required String effectiveUrl,
    String? probeContentType,
  }) {
    final list = <_CastCandidate>[];

    void add(
      String candidateUrl,
      String label, {
      String? contentType,
      String? streamType,
    }) {
      if (candidateUrl.isEmpty) return;

      final resolvedContentType = contentType ??
          _detectContentTypeFromUrlOrProbe(candidateUrl, probeContentType);
      final resolvedStreamType = streamType ?? _detectStreamType(candidateUrl);

      final exists = list.any(
        (e) =>
            e.url == candidateUrl &&
            e.contentType == resolvedContentType &&
            e.streamType == resolvedStreamType,
      );
      if (!exists) {
        list.add(_CastCandidate(
          url: candidateUrl,
          label: label,
          contentType: resolvedContentType,
          streamType: resolvedStreamType,
        ));
      }
    }

    final normalizedEffective = effectiveUrl.toLowerCase();
    final normalizedOriginal = originalUrl.toLowerCase();
    final isXtream = _isXtreamUrl(originalUrl);
    final isLiveXtream = _isLiveXtreamUrl(originalUrl);
    final isVodXtream = _isVodXtreamUrl(originalUrl);
    final isProxied = effectiveUrl.contains('/stream/');
    final isHls = _isHlsLikeUrl(originalUrl, probeContentType) ||
        _isHlsLikeUrl(effectiveUrl, probeContentType);

    if (isProxied && (isLiveXtream || isHls)) {
      add(effectiveUrl, 'proxied hls alt',
          contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
      add(effectiveUrl, 'proxied hls',
          contentType: 'application/x-mpegurl', streamType: 'LIVE');
      add(originalUrl, 'direct original hls alt',
          contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
      add(originalUrl, 'direct original hls',
          contentType: 'application/x-mpegurl', streamType: 'LIVE');
      if (normalizedOriginal.endsWith('.m3u8')) {
        add(
          originalUrl.replaceFirst(
              RegExp(r'\.m3u8$', caseSensitive: false), '.ts'),
          'xtream direct ts fallback',
          contentType: 'video/mp2t',
          streamType: 'LIVE',
        );
      }

      _log('Built media candidates', {
        'originalUrl': originalUrl,
        'effectiveUrl': effectiveUrl,
        'probeContentType': probeContentType,
        'isXtream': isXtream,
        'isProxied': isProxied,
        'candidates': list
            .map((candidate) => '${candidate.label}:${candidate.contentType}')
            .toList(),
      });

      return list;
    }

    // Probe-informed candidates first
    if (probeContentType == 'application/x-mpegurl' ||
        probeContentType == 'application/vnd.apple.mpegurl') {
      add(effectiveUrl, 'probe hls',
          contentType: 'application/x-mpegurl', streamType: 'LIVE');
      add(effectiveUrl, 'probe hls alt',
          contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
    } else if (probeContentType == 'video/mp2t') {
      add(effectiveUrl, 'probe ts',
          contentType: 'video/mp2t', streamType: 'LIVE');
    } else if (probeContentType == 'video/mp4') {
      add(effectiveUrl, 'probe mp4',
          contentType: 'video/mp4', streamType: 'BUFFERED');
    } else if (probeContentType == 'video/x-matroska' ||
        normalizedEffective.endsWith('.mkv') ||
        normalizedOriginal.endsWith('.mkv')) {
      add(effectiveUrl, 'probe mkv',
          contentType: 'video/x-matroska', streamType: 'BUFFERED');
    }

    if (normalizedEffective.endsWith('.m3u8') ||
        normalizedOriginal.endsWith('.m3u8')) {
      add(effectiveUrl, 'original hls',
          contentType: 'application/x-mpegurl', streamType: 'LIVE');
      add(effectiveUrl, 'hls alt',
          contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
      if (isProxied) {
        add(originalUrl, 'direct original hls',
            contentType: 'application/x-mpegurl', streamType: 'LIVE');
        add(originalUrl, 'direct original hls alt',
            contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
      }
      if (isXtream) {
        add(
            originalUrl.replaceFirst(
                RegExp(r'\.m3u8$', caseSensitive: false), '.ts'),
            'xtream ts fallback',
            contentType: 'video/mp2t',
            streamType: 'LIVE');
        add(
            originalUrl.replaceFirst(
                RegExp(r'\.m3u8$', caseSensitive: false), '.mp4'),
            'xtream mp4 fallback',
            contentType: 'video/mp4',
            streamType: 'BUFFERED');
      }
    } else if (normalizedEffective.endsWith('.ts') ||
        normalizedOriginal.endsWith('.ts')) {
      add(effectiveUrl, 'original ts',
          contentType: 'video/mp2t', streamType: 'LIVE');
      if (isProxied) {
        add(originalUrl, 'direct original ts',
            contentType: 'video/mp2t', streamType: 'LIVE');
      }
    } else if (normalizedEffective.endsWith('.mp4') ||
        normalizedOriginal.endsWith('.mp4')) {
      add(effectiveUrl, 'direct mp4',
          contentType: 'video/mp4', streamType: 'BUFFERED');
      if (isProxied) {
        add(originalUrl, 'direct original mp4',
            contentType: 'video/mp4', streamType: 'BUFFERED');
      }
    } else if (normalizedEffective.endsWith('.mkv') ||
        normalizedOriginal.endsWith('.mkv') ||
        probeContentType == 'application/octet-stream') {
      if (isVodXtream && normalizedOriginal.endsWith('.mkv')) {
        add(
          originalUrl.replaceFirst(
              RegExp(r'\.mkv$', caseSensitive: false), '.mp4'),
          'xtream direct mp4 fallback',
          contentType: 'video/mp4',
          streamType: 'BUFFERED',
        );
      }
      add(effectiveUrl, 'direct mkv',
          contentType: 'video/x-matroska', streamType: 'BUFFERED');
      if (isProxied) {
        add(originalUrl, 'direct original mkv',
            contentType: 'video/x-matroska', streamType: 'BUFFERED');
      }
    } else {
      // Generic IPTV URL — try all common formats
      add(effectiveUrl, 'primary hls',
          contentType: 'application/x-mpegurl', streamType: 'LIVE');
      add(effectiveUrl, 'primary hls alt',
          contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
      add(effectiveUrl, 'primary ts',
          contentType: 'video/mp2t', streamType: 'LIVE');
      if (isProxied) {
        add(originalUrl, 'direct generic hls',
            contentType: 'application/x-mpegurl', streamType: 'LIVE');
        add(originalUrl, 'direct generic hls alt',
            contentType: 'application/vnd.apple.mpegurl', streamType: 'LIVE');
        add(originalUrl, 'direct generic ts',
            contentType: 'video/mp2t', streamType: 'LIVE');
        add(originalUrl, 'direct generic mp4',
            contentType: 'video/mp4', streamType: 'BUFFERED');
      }
      if (isXtream && !isProxied) {
        add('$originalUrl.m3u8', 'xtream appended hls',
            contentType: 'application/x-mpegurl', streamType: 'LIVE');
        add('$originalUrl.ts', 'xtream appended ts',
            contentType: 'video/mp2t', streamType: 'LIVE');
        add('$originalUrl.mp4', 'xtream appended mp4',
            contentType: 'video/mp4', streamType: 'BUFFERED');
      } else if (isXtream && isProxied) {
        add('$originalUrl.ts', 'xtream proxied ts fallback',
            contentType: 'video/mp2t', streamType: 'LIVE');
        add('$originalUrl.mp4', 'xtream proxied mp4 fallback',
            contentType: 'video/mp4', streamType: 'BUFFERED');
      }
    }

    _log('Built media candidates', {
      'originalUrl': originalUrl,
      'effectiveUrl': effectiveUrl,
      'probeContentType': probeContentType,
      'isXtream': isXtream,
      'isProxied': isProxied,
      'candidates': list
          .map((candidate) => '${candidate.label}:${candidate.contentType}')
          .toList(),
    });

    return list;
  }

  String _detectContentTypeFromUrlOrProbe(
      String url, String? probeContentType) {
    if (probeContentType != null && probeContentType.isNotEmpty) {
      if (probeContentType.contains('mpegurl')) return 'application/x-mpegurl';
      if (probeContentType.contains('dash+xml')) return 'application/dash+xml';
      if (probeContentType.contains('mp2t')) return 'video/mp2t';
      if (probeContentType.contains('mp4')) return 'video/mp4';
    }
    return _detectContentType(url);
  }

  @override
  void onInit() {
    super.onInit();
    _log('Initializing CastService');
  }

  @override
  void onClose() {
    _cancelTimers();
    _cancelStreams();
    _currentSession?.close();
    super.onClose();
  }

  Future<List<cast.CastDevice>> discoverDevices() async {
    isDiscovering.value = true;
    connectionError.value = '';
    _lastFailure = null;
    _setStatus('Searching for Chromecast devices');

    try {
      final devices = await cast.CastDiscoveryService().search(
        timeout: _discoveryTimeout,
      );
      discoveredDevices.assignAll(devices);

      for (final d in devices) {
        _log('Discovered device', {
          'name': d.name,
          'host': d.host,
          'port': d.port,
        });
      }

      _setStatus(
        devices.isEmpty ? 'No Cast devices found' : 'Select a device to cast',
      );
      return devices;
    } catch (e) {
      connectionError.value = 'Discovery failed: $e';
      _setStatus(connectionError.value);
      return <cast.CastDevice>[];
    } finally {
      isDiscovering.value = false;
    }
  }

  Future<List<cast.CastDevice>> searchDevices() => discoverDevices();

  Future<bool> connectToDevice(
    cast.CastDevice device, {
    int retryCount = 0,
    bool showErrorFeedback = true,
  }) async {
    await disconnect(resetLastDevice: retryCount == 0);

    final token = ++_connectAttemptToken;
    _lastDevice = device;
    _lastFailure = null;
    _lastDiagnostic = null;
    _activeAppIdIndex = 0;
    _mediaSessionId = 0;
    _loadInFlight = false;
    _mediaLoadTriggered = false; // ← reset per connection
    _showErrorFeedbackForCurrentAttempt = showErrorFeedback;
    _isAdvancingMediaCandidate = false;
    _stage = 'diagnostics';

    castingDeviceName.value = device.name;
    castingType.value = 'chromecast';
    isConnecting.value = true;
    isCasting.value = false;
    remotePlayerState.value = 'IDLE';
    connectionError.value = '';
    _setStatus('Connecting to ${device.name}');

    final diagnostic = await NetworkDiagnostic.run(device);
    _lastDiagnostic = diagnostic;
    _log('Diagnostic', diagnostic.toMap());
    if (diagnostic.preferredHost != device.host) {
      _log('IPv4/IPv6 fallback selected', {
        'discoveredHost': device.host,
        'preferredHost': diagnostic.preferredHost,
        'candidateHosts': diagnostic.candidateHosts,
      });
    }

    if (!diagnostic.controlReachable) {
      final allowLinkLocalBypass = device.host.contains('%') ||
          device.host.toLowerCase().contains('fe80:');
      if (allowLinkLocalBypass) {
        _log('Preflight control probe failed for link-local host, continuing', {
          'deviceHost': device.host,
          'preferredHost': diagnostic.preferredHost,
          'candidateHosts': diagnostic.candidateHosts,
        });
      } else {
        _fail(
          stage: 'preflight-control-port',
          rawError: 'Cast control port not reachable',
        );
        isConnecting.value = false;
        return false;
      }
    }

    if (diagnostic.informationalPortsBlocked) {
      _log('Ports 8010/8011 blocked - informational only, continuing', {
        '8010': diagnostic.port8010Open,
        '8011': diagnostic.port8011Open,
      });
    }

    // Ensure pre-compute has had time to run; if not, do it now inline
    if (_precomputedProxyUrl == null && _pendingMediaUrl != null) {
      _log('Pre-compute not ready, running inline now');
      await _precomputeMedia(
        url: _pendingMediaUrl!,
        referrer: _pendingReferrer,
        userAgent: _pendingUserAgent,
      );
    }
    final variants = await _expandConnectionVariants(device);
    _log('Prepared connection variants', {
      'variants': variants.map((e) => '${e.host}:${e.port}').toList(),
    });

    Object? lastError;

    for (final variant in variants) {
      if (token != _connectAttemptToken) return false;

      try {
        _stage = 'session-start';
        _setStatus('Opening Cast session to ${variant.name}');
        _currentSession = await cast.CastSessionManager().startSession(
          variant,
          _connectTimeout,
        );

        if (_currentSession == null) {
          throw Exception('startSession returned null');
        }

        _attachSessionListeners(variant);
        _launchReceiverApp();
        _startConnectTimer();
        _startHandshakeTimer();

        return true;
      } catch (e) {
        lastError = e;
        _log('Session start failed', {
          'host': variant.host,
          'port': variant.port,
          'error': e.toString(),
        });
        await _cleanupCurrentAttempt();
      }
    }

    _fail(
      stage: 'session-start',
      rawError: '${lastError ?? "Unknown Cast session failure"}',
    );

    if (retryCount < _retryDelays.length) {
      final delay = _retryDelays[retryCount];
      _setStatus('Retrying in ${delay}s');
      await Future<void>.delayed(Duration(seconds: delay));
      return connectToDevice(
        device,
        retryCount: retryCount + 1,
        showErrorFeedback: showErrorFeedback,
      );
    }

    isConnecting.value = false;
    return false;
  }

  void _attachSessionListeners(cast.CastDevice device) {
    _stateSub?.cancel();
    _messageSub?.cancel();

    _stateSub = _currentSession!.stateStream.listen(
      (state) async {
        _log('Session state', {'state': state.toString(), 'stage': _stage});

        if (state == cast.CastSessionState.connected) {
          _log('Cast session connected');
          return;
        }

        if (state == cast.CastSessionState.closed) {
          _log('Session closed',
              {'stage': _stage, 'loadInFlight': _loadInFlight});

          // ── KEY FIX ──────────────────────────────────────────────────────────
          // Ignore spurious closes during early handshake stages
          if (_stage == 'session-start' || _stage == 'receiver-launch') {
            _log('Ignoring early close during handshake (normal for some TVs)');
            return;
          }

          // Also ignore close if we are in the middle of loading media
          // (some TVs close the control channel briefly when starting playback)
          if (_stage == 'receiver-ready' && _loadInFlight) {
            _log(
                'Ignoring close during media load probe — keeping session alive');
            return;
          }

          if (_stage == 'media-load-primary hls' ||
              _stage == 'media-load-probe hls' ||
              _stage.startsWith('media-load-')) {
            // Session closed while we were loading — try next candidate
            _log('Session closed during media load, trying next candidate');
            await _scheduleTryNextMediaCandidate();
            return;
          }

          if (isConnecting.value || isCasting.value) {
            _fail(stage: _stage, rawError: 'Session closed unexpectedly');
          }

          await disconnect(resetLastDevice: false, clearUiState: false);
        }
      },
      onError: (error) async {
        _fail(stage: 'session-state', rawError: error.toString());
        await disconnect(resetLastDevice: false, clearUiState: false);
      },
    );

    _messageSub = _currentSession!.messageStream.listen(
      (message) async {
        _log('Message', message);
        final type = message['type']?.toString() ?? '';

        switch (type) {
          case 'RECEIVER_STATUS':
            _handleReceiverStatus(message);
            break;
          case 'MEDIA_STATUS':
            _handleMediaStatus(message);
            break;
          case 'LOAD_FAILED':
          case 'INVALID_REQUEST':
            final candidate = _mediaCandidates.isNotEmpty &&
                    _mediaCandidateIndex >= 0 &&
                    _mediaCandidateIndex < _mediaCandidates.length
                ? _mediaCandidates[_mediaCandidateIndex]
                : null;
            _log('Media load failed ($type), trying next candidate', {
              'candidateLabel': candidate?.label,
              'candidateUrl': candidate?.url,
              'candidateContentType': candidate?.contentType,
              'candidateIndex': _mediaCandidateIndex,
              'candidateCount': _mediaCandidates.length,
            });
            await Future.delayed(const Duration(milliseconds: 500));
            await _scheduleTryNextMediaCandidate();
            break;
          case 'LAUNCH_ERROR':
            _log('Receiver launch error');
            if (!await _tryNextReceiverApp()) {
              _fail(
                  stage: 'receiver-launch',
                  rawError: 'All receiver apps failed');
            }
            break;
        }
      },
      onError: (error) async {
        _fail(stage: 'message-stream', rawError: error.toString());
        await disconnect(resetLastDevice: false, clearUiState: false);
      },
    );
  }

  void _launchReceiverApp() {
    if (_currentSession == null) return;

    _stage = 'receiver-launch';
    final appId = _receiverAppIds[_activeAppIdIndex];
    _setStatus('Launching receiver app $appId');

    _currentSession!.sendMessage(cast.CastSession.kNamespaceReceiver, {
      'type': 'LAUNCH',
      'appId': appId,
      'requestId': _safeRequestId(),
    });

    _currentSession!.sendMessage(cast.CastSession.kNamespaceReceiver, {
      'type': 'GET_STATUS',
      'requestId': _safeRequestId(),
    });
  }

  Future<bool> _tryNextReceiverApp() async {
    if (_activeAppIdIndex >= _receiverAppIds.length - 1) return false;
    _activeAppIdIndex++;
    _log('Trying next receiver app',
        {'appId': _receiverAppIds[_activeAppIdIndex]});
    _launchReceiverApp();
    _startHandshakeTimer();
    return true;
  }

  void _handleReceiverStatus(Map<String, dynamic> message) async {
    final status = message['status'];
    final applications = status is Map ? status['applications'] : null;

    if (applications is List && applications.isNotEmpty) {
      _cancelHandshakeTimer();
      _cancelConnectTimer();
      _stage = 'receiver-ready';

      isConnecting.value = true;
      isCasting.value = false;

      _setStatus('Receiver ready. Sending media load request');

      // ── KEY FIX: use _mediaLoadTriggered instead of _loadInFlight ──────────
      // _loadInFlight can be reset; _mediaLoadTriggered is set once per session
      if (_mediaLoadTriggered) {
        _log(
            'Skipping duplicate LOAD trigger (already triggered this session)');
        return;
      }

      _mediaLoadTriggered = true;
      _loadInFlight = true;
      await _loadCurrentMedia();
    }
  }

  void _handleMediaStatus(Map<String, dynamic> message) {
    final statuses = message['status'];
    if (statuses is! List || statuses.isEmpty) return;

    final status = statuses.first;
    if (status is! Map) return;

    _log('MEDIA_STATUS_DETAIL', {'status': status});

    final mediaSessionId = status['mediaSessionId'];
    if (mediaSessionId is int) _mediaSessionId = mediaSessionId;

    final playerState = status['playerState']?.toString() ?? 'UNKNOWN';
    final idleReason = status['idleReason']?.toString();
    remotePlayerState.value = playerState;

    _setStatus(
      idleReason == null
          ? 'TV player state: $playerState'
          : 'TV player state: $playerState ($idleReason)',
    );

    if (playerState == 'PLAYING' ||
        playerState == 'BUFFERING' ||
        playerState == 'PAUSED') {
      _cancelConnectTimer();
      _cancelHandshakeTimer();
      _cancelLoadTimer();
      isConnecting.value = false;
      isCasting.value = true;
      _loadInFlight = false;
      _log('🎉 CASTING ACTIVE — TV is playing media!');
    }

    if (playerState == 'IDLE' && idleReason != null) {
      if (idleReason == 'ERROR' ||
          idleReason == 'CANCELLED' ||
          idleReason == 'INTERRUPTED') {
        unawaited(_scheduleTryNextMediaCandidate());
      }
    }
  }

  VoidCallback? onCastingStarted;
  Future<void> _loadCurrentMedia() async {
    onCastingStarted?.call();
    final originalUrl = _pendingMediaUrl;
    final title = _pendingMediaTitle ?? '';
    final thumbnailUrl = _pendingMediaThumbnail;
    final referrer = _pendingReferrer;
    final userAgent = _pendingUserAgent;

    if (originalUrl == null || originalUrl.isEmpty) {
      _fail(stage: 'media-prepare', rawError: 'No active media URL found');
      return;
    }
    List<_CastCandidate> candidates;

    // Use pre-computed data if available (fast path)
    if (_precomputedProxyUrl != null && _precomputedCandidates.isNotEmpty) {
      _log('Using pre-computed proxy URL and candidates');
      candidates = _precomputedCandidates;
    } else {
      // Fallback: compute now (slow path)
      _log('Pre-compute not available, computing now');

      final probe = await _probeStream(
        originalUrl,
        referrer: referrer,
        userAgent: userAgent,
      );
      _log('Stream probe result', probe.toMap());
      final proxyUrl = await IPTVProxyService.startProxy(
        originalUrl,
        referrer: referrer,
        userAgent: userAgent,
      );

      if (proxyUrl.isEmpty) {
        _fail(stage: 'media-prepare', rawError: 'Proxy server failed to start');
        return;
      }
      candidates = _buildMediaCandidatesFromProbe(
        originalUrl: originalUrl,
        effectiveUrl: proxyUrl,
        probeContentType: probe.contentType,
      );
    }

    _mediaCandidates = candidates;
    _mediaCandidateIndex = 0;

    if (_mediaCandidates.isEmpty) {
      _fail(
          stage: 'media-prepare',
          rawError: 'No valid media candidates generated');
      return;
    }

    final first = _mediaCandidates.first;

    _log('Loading first candidate', {
      'label': first.label,
      'url': first.url,
      'contentType': first.contentType,
      'streamType': first.streamType,
    });

    await loadMedia(
      first.url,
      CastMedia(
        title: title.isNotEmpty ? title : _deriveTitle(first.url),
        subtitle: castingDeviceName.value,
        thumbnailUrl: thumbnailUrl,
        referrer: referrer,
        userAgent: userAgent,
        contentType: first.contentType,
        streamType: first.streamType,
        contentId: first.url.hashCode.toString(),
      ),
    );
  }

  Future<bool> loadMedia(String url, CastMedia metadata) async {
    final session = _currentSession;
    if (session == null) {
      _fail(stage: 'media-load', rawError: 'No active cast session');
      return false;
    }

    final candidate = _mediaCandidates[_mediaCandidateIndex];
    _stage = 'media-load-${candidate.label}';
    _mediaSessionId = 0;

    _setStatus('Loading media: ${candidate.label}');
    _log('LOAD', {
      'url': url,
      'contentType': metadata.contentType,
      'streamType': metadata.streamType,
      'title': metadata.title,
      'referrer': metadata.referrer,
      'userAgent': metadata.userAgent,
      'isXtream': _isXtreamUrl(_pendingMediaUrl ?? url),
      'isProxyUrl': url.contains('/stream/'),
    });

    session.sendMessage(cast.CastSession.kNamespaceMedia, {
      'type': 'LOAD',
      'requestId': _safeRequestId(),
      'media': {
        'contentId': url,
        'contentType': metadata.contentType,
        'streamType': metadata.streamType,
        'metadata': {
          'type': 0,
          'metadataType': 0,
          'title': metadata.title,
          'subtitle': metadata.subtitle,
          if (metadata.thumbnailUrl != null &&
              metadata.thumbnailUrl!.isNotEmpty)
            'images': [
              {'url': metadata.thumbnailUrl}
            ],
        },
        'customData': {
          'contentId': metadata.contentId,
        },
      },
      'autoplay': true,
      'currentTime': 0,
    });

    _startLoadTimer();
    return true;
  }

  Future<void> _scheduleTryNextMediaCandidate() async {
    if (_isAdvancingMediaCandidate) {
      _log(
          'Candidate advance already in progress, skipping duplicate trigger', {
        'candidateIndex': _mediaCandidateIndex,
        'candidateCount': _mediaCandidates.length,
      });
      return;
    }

    _isAdvancingMediaCandidate = true;
    try {
      await _tryNextMediaCandidate();
    } finally {
      _isAdvancingMediaCandidate = false;
    }
  }

  Future<void> _tryNextMediaCandidate() async {
    _cancelLoadTimer();

    if (_mediaCandidateIndex >= _mediaCandidates.length - 1) {
      _handleExhaustedMediaCandidates();
      return;
    }

    _mediaCandidateIndex++;
    final next = _mediaCandidates[_mediaCandidateIndex];

    _log('Trying next candidate', {
      'index': _mediaCandidateIndex,
      'label': next.label,
      'url': next.url,
    });

    await loadMedia(
      next.url,
      CastMedia(
        title: (_pendingMediaTitle != null && _pendingMediaTitle!.isNotEmpty)
            ? _pendingMediaTitle!
            : _deriveTitle(next.url),
        subtitle: castingDeviceName.value,
        thumbnailUrl: _pendingMediaThumbnail,
        referrer: _pendingReferrer,
        userAgent: _pendingUserAgent,
        contentType: next.contentType,
        streamType: next.streamType,
        contentId: next.url.hashCode.toString(),
      ),
    );
  }

  void _handleExhaustedMediaCandidates() {
    _fail(stage: 'media-load', rawError: 'All media candidates failed');
  }

  Future<void> syncPendingMediaToActiveSession() async {
    if (_currentSession == null ||
        _pendingMediaUrl == null ||
        _pendingMediaUrl!.isEmpty) {
      return;
    }

    _log('Syncing pending media to active Cast session', {
      'url': _pendingMediaUrl,
      'isCasting': isCasting.value,
      'isConnecting': isConnecting.value,
    });

    _cancelLoadTimer();
    _loadInFlight = true;
    _mediaLoadTriggered = true;
    _mediaSessionId = 0;
    remotePlayerState.value = 'IDLE';

    await _loadCurrentMedia();
  }

  Future<void> disconnect({
    bool resetLastDevice = false,
    bool clearUiState = true,
  }) async {
    _connectAttemptToken++;
    _cancelTimers();
    _cancelStreams();

    try {
      await cast.CastSessionManager().endAllSessions();
    } catch (_) {}

    try {
      await _currentSession?.close();
    } catch (_) {}

    _currentSession = null;

    if (resetLastDevice) _lastDevice = null;

    isConnecting.value = false;
    isCasting.value = false;
    remotePlayerState.value = 'IDLE';
    _mediaSessionId = 0;
    _mediaCandidates = const <_CastCandidate>[];
    _mediaCandidateIndex = 0;
    _activeAppIdIndex = 0;
    _loadInFlight = false;
    _mediaLoadTriggered = false;
    _isAdvancingMediaCandidate = false;
    _stage = 'idle';

    if (clearUiState) {
      castingDeviceName.value = '';
      castingType.value = '';
      castStatus.value = 'Idle';
    }
  }

  void play() {
    if (_mediaSessionId == 0) {
      _showErrorSnack('No active Cast media session');
      return;
    }
    remotePlayerState.value = 'PLAYING';
    _currentSession?.sendMessage(cast.CastSession.kNamespaceMedia, {
      'type': 'PLAY',
      'mediaSessionId': _mediaSessionId,
      'requestId': _safeRequestId(),
    });
  }

  void pause() {
    if (_mediaSessionId == 0) {
      _showErrorSnack('No active Cast media session');
      return;
    }
    remotePlayerState.value = 'PAUSED';
    _currentSession?.sendMessage(cast.CastSession.kNamespaceMedia, {
      'type': 'PAUSE',
      'mediaSessionId': _mediaSessionId,
      'requestId': _safeRequestId(),
    });
  }

  void stop() {
    if (_mediaSessionId != 0) {
      _currentSession?.sendMessage(cast.CastSession.kNamespaceMedia, {
        'type': 'STOP',
        'mediaSessionId': _mediaSessionId,
        'requestId': _safeRequestId(),
      });
    }

    unawaited(disconnect(resetLastDevice: false));

    _pendingMediaUrl = null;
    _pendingMediaTitle = null;
    _pendingMediaThumbnail = null;
    _pendingReferrer = null;
    _pendingUserAgent = null;
    _precomputedProxyUrl = null;
    _precomputedCandidates = const <_CastCandidate>[];
  }

  Future<void> retryLastCast() async {
    final device = _lastDevice;
    if (device == null) {
      _showErrorSnack('No previous Cast device available');
      return;
    }
    if (_pendingMediaUrl == null || _pendingMediaUrl!.isEmpty) {
      _showErrorSnack('No media available to retry');
      return;
    }
    await connectToDevice(device);
  }

  void showDeviceDialog(BuildContext context) {
    connectionError.value = '';
    _lastFailure = null;
    _lastDiagnostic = null;
    if (!isDiscovering.value) {
      _setStatus('Searching for Chromecast devices');
    }
    if (!isDiscovering.value) {
      unawaited(discoverDevices());
    }
    CastDialog.show(context);
  }

  Future<NetworkDiagnosticResult?> checkNetwork({
    cast.CastDevice? device,
    bool showSuccessMessage = true,
  }) async {
    final targetDevice = device ?? _lastDevice;
    if (targetDevice == null) {
      _showErrorSnack('No Cast device available for network diagnostics.');
      return null;
    }

    _setStatus('Checking network for ${targetDevice.name}');
    final diagnostic = await NetworkDiagnostic.run(targetDevice);
    _lastDevice = targetDevice;
    _lastDiagnostic = diagnostic;
    _log('Manual network diagnostic', diagnostic.toMap());

    if (showSuccessMessage) {
      final summary = diagnostic.sameSubnet
          ? 'Same subnet detected. Review ports and TV guidance below.'
          : 'Subnet mismatch detected. Connect both devices to the same Wi-Fi/SSID.';
      Get.snackbar(
        'Network Check',
        summary,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 4),
      );
    }

    return diagnostic;
  }

  Future<void> copyDiagnosticReport() async {
    final report = buildDiagnosticReport();
    await Clipboard.setData(ClipboardData(text: report));
    Get.snackbar(
      'Diagnostics',
      'Diagnostic report copied to clipboard',
      backgroundColor: Colors.black87,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  String buildDiagnosticReport() {
    final d = _lastDiagnostic;
    final f = _lastFailure;
    return <String>[
      'Cast Diagnostic Report',
      'Device: ${_lastDevice?.name ?? "unknown"}',
      'Host: ${d?.host ?? "unknown"}',
      'Local address: ${d?.primaryLocalAddress ?? "unknown"}',
      'Same subnet: ${d?.sameSubnet ?? false}',
      'Port ${d?.port ?? 8009}: ${d?.primaryReachable ?? false}',
      'Port 8008: ${d?.port8008Open ?? false}',
      'Port 8009: ${d?.port8009Open ?? false}',
      'Port 8010: ${d?.port8010Open ?? false}',
      'Port 8011: ${d?.port8011Open ?? false}',
      'Stage: $_stage',
      'Status: ${castStatus.value}',
      'Error: ${connectionError.value}',
      'Failure Type: ${f?.type.name ?? "none"}',
      'Pre-computed proxy: ${_precomputedProxyUrl ?? "none"}',
      if (f != null) ...[
        '',
        'Guidance:',
        ...f.actionItems.map((item) => '- $item'),
      ],
      if (d != null) ...[
        '',
        'Detected local addresses:',
        ...d.localAddresses.map((item) => '- $item'),
      ],
      '',
      'Recent logs:',
      ...debugLogs.reversed.take(25).toList().reversed,
    ].join('\n');
  }

  Future<void> testYouTube() async {
    try {
      if (Platform.isAndroid) {
        const intent = AndroidIntent(
          action: 'action_view',
          data: 'vnd.youtube://',
          package: 'com.google.android.youtube',
        );
        await intent.launch();
        return;
      }
      final uri = Uri.parse('https://www.youtube.com');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      final uri = Uri.parse('https://www.youtube.com');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> openSystemCastSettings() async {
    if (!Platform.isAndroid) {
      Get.snackbar(
        'Screen Cast',
        'System screen cast is only available on Android devices.',
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    const intents = <AndroidIntent>[
      AndroidIntent(action: 'android.settings.CAST_SETTINGS'),
      AndroidIntent(action: 'android.settings.WIFI_DISPLAY_SETTINGS'),
      AndroidIntent(
        action: 'android.settings.SETTINGS',
        package: 'com.android.settings',
      ),
    ];

    for (final intent in intents) {
      try {
        await intent.launch();
        _setStatus('Opened Android screen cast settings');
        Get.snackbar(
          'Screen Cast',
          'Use Android screen cast / Smart View / Wireless display to mirror playback to the TV.',
          backgroundColor: Colors.black87,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 5),
        );
        return;
      } catch (_) {
        // Try the next settings intent.
      }
    }

    Get.snackbar(
      'Screen Cast',
      'Unable to open cast settings automatically. Open phone Settings and search for "Cast", "Smart View", or "Wireless display".',
      backgroundColor: Colors.black87,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 6),
    );
  }

  Future<void> useScreenMirroringFallback() async {
    _log('Switching to system screen mirroring fallback');
    await disconnect(resetLastDevice: false);
    await openSystemCastSettings();
  }

  Widget get airPlayButton {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return IconButton(
        icon: Icon(
          Icons.airplay,
          color: isCasting.value ? Colors.blue : Colors.white,
        ),
        onPressed: () {
          Get.snackbar(
            'AirPlay',
            'Use Control Center',
            backgroundColor: Colors.black87,
            colorText: Colors.white,
            duration: const Duration(seconds: 3),
          );
        },
      );
    }
    return const SizedBox.shrink();
  }

  // ─── PRIVATE HELPERS ─────────────────────────────────────────────────────────

  Future<List<cast.CastDevice>> _expandConnectionVariants(
      cast.CastDevice device) async {
    final variants = <cast.CastDevice>[];
    final seen = <String>{};

    void add(String host, String suffix) {
      final key = '$host:${device.port}';
      if (!seen.add(key)) return;
      variants.add(cast.CastDevice(
        serviceName: '${device.serviceName}-$suffix',
        name: device.name,
        host: host,
        port: device.port,
        extras: device.extras,
      ));
    }

    final candidateHosts =
        await NetworkDiagnostic.resolveCandidateHosts(device);
    for (var i = 0; i < candidateHosts.length; i++) {
      add(candidateHosts[i], i == 0 ? 'preferred' : 'candidate-$i');
    }

    if (variants.isEmpty) {
      add(device.host, 'original');
    }

    return variants;
  }

  String _detectContentType(String url) {
    final u = url.toLowerCase();
    if (u.contains('.m3u8')) return 'application/vnd.apple.mpegurl';
    if (u.contains('.mpd')) return 'application/dash+xml';
    if (u.contains('.mp4')) return 'video/mp4';
    if (u.contains('.mkv')) return 'video/x-matroska';
    if (u.contains('.ts')) return 'video/mp2t';
    return 'application/x-mpegurl';
  }

  String _detectStreamType(String url) {
    final u = url.toLowerCase();
    if (u.contains('/live/') || u.contains('.m3u8') || u.contains('.ts')) {
      return 'LIVE';
    }
    return 'BUFFERED';
  }

  String _deriveTitle(String url) {
    final last = url.split('/').last;
    return last.isEmpty ? 'IPTV Stream' : last;
  }

  bool _isXtreamUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('/live/') ||
        lower.contains('/movie/') ||
        lower.contains('/series/') ||
        lower.contains('username=') ||
        lower.contains('password=');
  }

  bool _isLiveXtreamUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('/live/');
  }

  bool _isVodXtreamUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('/movie/') || lower.contains('/series/');
  }

  bool _isHlsLikeUrl(String url, String? contentType) {
    final lowerUrl = url.toLowerCase();
    final lowerType = contentType?.toLowerCase() ?? '';
    return lowerUrl.contains('.m3u8') ||
        lowerType.contains('mpegurl') ||
        lowerType.contains('application/vnd.apple.mpegurl') ||
        lowerType.contains('application/x-mpegurl');
  }

  void _startConnectTimer() {
    _cancelConnectTimer();
    _connectTimer = Timer(_connectTimeout, () async {
      if (_mediaSessionId == 0 &&
          (isConnecting.value || _currentSession != null)) {
        _fail(
          stage: 'connect-timeout',
          rawError: 'Chromecast did not complete the receiver handshake',
        );
        await disconnect(resetLastDevice: false, clearUiState: false);
      }
    });
  }

  void _startHandshakeTimer() {
    _cancelHandshakeTimer();
    _handshakeTimer = Timer(_receiverHandshakeTimeout, () async {
      final switched = await _tryNextReceiverApp();
      if (!switched) {
        _fail(
          stage: 'receiver-handshake-timeout',
          rawError: 'Receiver handshake timed out after 30 seconds',
        );
        await disconnect(resetLastDevice: false, clearUiState: false);
      }
    });
  }

  void _startLoadTimer() {
    _cancelLoadTimer();
    _loadTimer = Timer(_loadWatchdogTimeout, () async {
      if (_mediaSessionId == 0) {
        _log('Load watchdog fired', {
          'candidateIndex': _mediaCandidateIndex,
          'total': _mediaCandidates.length,
        });

        if (_mediaCandidateIndex < _mediaCandidates.length - 1) {
          await _tryNextMediaCandidate();
        } else {
          _fail(
            stage: 'media-load-timeout',
            rawError: 'Receiver launched, but TV never started media playback. '
                'The stream format may be unsupported.',
          );
        }
      }
    });
  }

  Future<void> _cleanupCurrentAttempt() async {
    _cancelTimers();
    _cancelStreams();
    try {
      await _currentSession?.close();
    } catch (_) {}
    _currentSession = null;
  }

  void _cancelTimers() {
    _cancelConnectTimer();
    _cancelHandshakeTimer();
    _cancelLoadTimer();
  }

  void _cancelConnectTimer() {
    _connectTimer?.cancel();
    _connectTimer = null;
  }

  void _cancelHandshakeTimer() {
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
  }

  void _cancelLoadTimer() {
    _loadTimer?.cancel();
    _loadTimer = null;
  }

  void _cancelStreams() {
    _stateSub?.cancel();
    _messageSub?.cancel();
    _stateSub = null;
    _messageSub = null;
  }

  void _fail({required String stage, required String rawError}) {
    _stage = stage;
    final diagnostic = _lastDiagnostic;
    final failure = diagnostic == null
        ? const CastFailureInfo(
            type: CastFailureType.unknown,
            title: 'Cast failed',
            message: 'Unknown Cast failure.',
            actionItems: [],
          )
        : NetworkDiagnostic.classify(
            diagnostic: diagnostic,
            stage: stage,
            rawError: rawError,
          );

    _lastFailure = failure;
    connectionError.value = TvGuidance.issueMessage(failure.type);
    _setStatus(connectionError.value);

    _log('FAIL', {
      'stage': stage,
      'rawError': rawError,
      'failureType': failure.type.name,
    });

    final guidanceSuffix = failure.actionItems.isEmpty
        ? ''
        : '\n\nNext steps:\n${failure.actionItems.take(3).map((item) => '• $item').join('\n')}';
    if (_showErrorFeedbackForCurrentAttempt) {
      _showErrorSnack('${failure.message}$guidanceSuffix');
    }
  }

  int _safeRequestId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return now.clamp(1, 2147483647).toInt();
  }

  void _setStatus(String status) {
    castStatus.value = status;
    _log(status);
  }

  void _showErrorSnack(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }
      Get.snackbar(
        'Cast Error',
        message,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 4),
        mainButton: TextButton(
          onPressed: retryLastCast,
          child: const Text('Retry', style: TextStyle(color: Colors.white)),
        ),
      );
    });
  }

  void _log(String message, [Map<String, dynamic>? details]) {
    final time = DateTime.now().toIso8601String().substring(11, 19);
    final line = details == null
        ? '[CAST][$time] $message'
        : '[CAST][$time] $message | $details';
    debugPrint(line);
    debugLogs.add(line);
    while (debugLogs.length > 150) {
      debugLogs.removeAt(0);
    }
  }
}

// ─── SUPPORT CLASSES ─────────────────────────────────────────────────────────

class CastMedia {
  const CastMedia({
    required this.title,
    required this.subtitle,
    required this.contentType,
    required this.streamType,
    required this.contentId,
    this.thumbnailUrl,
    this.referrer,
    this.userAgent,
  });

  final String title;
  final String subtitle;
  final String contentType;
  final String streamType;
  final String contentId;
  final String? thumbnailUrl;
  final String? referrer;
  final String? userAgent;
}

class _CastCandidate {
  const _CastCandidate({
    required this.url,
    required this.label,
    required this.contentType,
    required this.streamType,
  });

  final String url;
  final String label;
  final String contentType;
  final String streamType;
}
