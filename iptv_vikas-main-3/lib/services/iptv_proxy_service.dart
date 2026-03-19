import 'dart:convert';

import 'dart:io';
import 'dart:typed_data';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

class IPTVProxyService {
  static HttpServer? _server;
  static const int port = 8787;
  static String? _preferredInterface;

  // Session-based storage: sessionId → ProxySession
  static final Map<String, _ProxySession> _sessions = {};

  static Future<String> startProxy(
    String originalUrl, {
    String? referrer,
    String? userAgent,
    String? preferredInterface,
  }) async {
    _preferredInterface = preferredInterface;
    final ip = await _getLocalIp(preferredInterface: _preferredInterface);

    // Session ID = base64 of "url||referrer||userAgent"
    final sessionId = _makeSessionId(originalUrl, referrer, userAgent);

    // Create or update session
    _sessions[sessionId] = _ProxySession(
      sourceUrl: originalUrl,
      referrer: referrer,
      userAgent: userAgent,
    );

    final isPlaylist = _looksLikePlaylist(originalUrl);
    final proxyUrl = isPlaylist
        ? 'http://$ip:$port/stream/$sessionId/index.m3u8'
        : 'http://$ip:$port/stream/$sessionId';

    if (_server != null) {
      return proxyUrl;
    }

    final router = Router();

    // ─── PLAYLIST ROUTE ───────────────────────────────────────────────────────
    Future<Response> handleStreamRequest(String sessionId) async {
      final session = _sessions[sessionId];
      if (session == null) {
        print('[PROXY] Session not found | sessionId: $sessionId');
        return Response.notFound('Session not found');
      }

      if (!_looksLikePlaylist(session.sourceUrl)) {
        print(
          '[PROXY] Raw asset requested | sessionId: $sessionId, url: ${session.sourceUrl}',
        );
        return _fetchAndStreamAsset(session);
      }

      print(
        '[PROXY] Playlist requested | sessionId: $sessionId, url: ${session.sourceUrl}',
      );

      final localIp =
          await _getLocalIp(preferredInterface: _preferredInterface);
      final headers = _buildHeaders(
        session,
        upstreamUrl: session.sourceUrl,
        playlistUrl: session.sourceUrl,
      );

      // Fetch fresh playlist every time (important for token URLs)
      _UpstreamResponse response;
      try {
        response = await _sendUpstreamRequest(
          session,
          session.sourceUrl,
          headers: headers,
        );
      } catch (e) {
        return Response.internalServerError(body: 'Playlist fetch error: $e');
      }

      if (response.statusCode != 200) {
        return Response.internalServerError(
            body: 'Upstream ${response.statusCode}');
      }

      String playlist = utf8.decode(response.bodyBytes, allowMalformed: true);
      session.lastPlaylistUrl = response.effectiveUrl ?? session.sourceUrl;
      final base = session.lastPlaylistUrl!
          .substring(0, session.lastPlaylistUrl!.lastIndexOf('/') + 1);

      // Master playlist handling
      if (playlist.contains('#EXT-X-STREAM-INF')) {
        final variantUrl = _extractFirstVariantUrl(playlist, base);
        if (variantUrl != null) {
          try {
            final variantHeaders = _buildHeaders(
              session,
              upstreamUrl: variantUrl,
              playlistUrl: session.lastPlaylistUrl,
            );
            final variantResp = await _sendUpstreamRequest(
              session,
              variantUrl,
              headers: variantHeaders,
            );
            if (variantResp.statusCode == 200) {
              playlist =
                  utf8.decode(variantResp.bodyBytes, allowMalformed: true);
              session.lastPlaylistUrl = variantResp.effectiveUrl ?? variantUrl;
              final variantBase = session.lastPlaylistUrl!.substring(
                0,
                session.lastPlaylistUrl!.lastIndexOf('/') + 1,
              );
              playlist = _rewritePlaylist(
                  playlist, variantBase, localIp, session, sessionId);
              return Response.ok(playlist, headers: _playlistHeaders());
            }
          } catch (_) {}
        }
      }

      // Regular media playlist
      playlist = _trimPlaylistToLiveEdge(playlist);
      playlist = _rewritePlaylist(playlist, base, localIp, session, sessionId);

      return Response.ok(playlist, headers: _playlistHeaders());
    }

    router.get('/stream/<sessionId>',
        (Request request, String sessionId) async {
      return handleStreamRequest(sessionId);
    });

    router.get('/stream/<sessionId>/index.m3u8',
        (Request request, String sessionId) async {
      return handleStreamRequest(sessionId);
    });

    // ─── SEGMENT ROUTE ────────────────────────────────────────────────────────
    // Fix 2: .ts extension strip karo segment route mein
    router.get('/seg/<sessionId>/<segId>',
        (Request request, String sessionId, String segId) async {
      final cleanSegId =
          segId.endsWith('.ts') ? segId.substring(0, segId.length - 3) : segId;

      final session = _sessions[sessionId];
      if (session == null) return Response.notFound('Session not found');

      final cached = session.segmentCache[cleanSegId]; // ← cleanSegId
      if (cached != null) {
        print('[PROXY] Cache hit | segId: $cleanSegId');
        return Response.ok(cached, headers: {
          'Content-Type': 'video/MP2T',
          'Access-Control-Allow-Origin': '*',
        });
      }

      final url = session.segmentUrls[cleanSegId]; // ← cleanSegId
      if (url == null) {
        print(
            '[PROXY] Segment not found | segId: $cleanSegId, available: ${session.segmentUrls.keys.take(5).toList()}');
        return Response.notFound('Segment $cleanSegId not found');
      }

      final inFlight = session.inFlightSegments[cleanSegId];
      if (inFlight != null) {
        print('[PROXY] Awaiting in-flight fetch | segId: $cleanSegId');
        return inFlight;
      }

      print('[PROXY] Cache miss, fetching | segId: $cleanSegId');
      final future = _fetchAndStreamSegment(cleanSegId, url, session);
      session.inFlightSegments[cleanSegId] = future;
      future.whenComplete(() {
        if (identical(session.inFlightSegments[cleanSegId], future)) {
          session.inFlightSegments.remove(cleanSegId);
        }
      });
      return future;
    });

    router.options(
        '/<ignored|.*>',
        (Request request) => Response.ok('', headers: {
              'Access-Control-Allow-Origin': '*',
              'Access-Control-Allow-Methods': 'GET, OPTIONS',
              'Access-Control-Allow-Headers': '*',
            }));

    final handler = const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addHandler(router.call);

    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
    print('[IPTVProxyService] Proxy server started | '
        '{address: ${_server!.address.address}, port: ${_server!.port}}');

    _server!.autoCompress = false;
    _server!.idleTimeout = const Duration(minutes: 10);

    return proxyUrl;
  }

  // ─── HELPERS ──────────────────────────────────────────────────────────────

  static String _makeSessionId(
      String url, String? referrer, String? userAgent) {
    final raw = '$url|${referrer ?? ''}|${userAgent ?? ''}';
    return base64Url.encode(utf8.encode(raw)).replaceAll('=', '');
  }

  static String _rewritePlaylist(String playlist, String base, String localIp,
      _ProxySession session, String sessionId) {
    _updateSegmentMappings(playlist, base, session);

    playlist = playlist.replaceAllMapped(
      RegExp(r'^(?!#)(.+)$', multiLine: true),
      (match) {
        final line = match.group(1)!.trim();
        if (line.isEmpty) return line;
        final absoluteUrl = line.startsWith('http')
            ? line
            : Uri.parse(base).resolve(line).toString();
        final segId = _makeAssetId('seg', absoluteUrl);
        return 'http://$localIp:$port/seg/$sessionId/$segId.ts';
      },
    );

    // Rewrite URI= keys too (for encryption)
    playlist = playlist.replaceAllMapped(
      RegExp(r'URI="([^"]+)"'),
      (match) {
        final uri = match.group(1)!;
        final absoluteUrl = uri.startsWith('http')
            ? uri
            : Uri.parse(base).resolve(uri).toString();
        final segId = _makeAssetId('key', absoluteUrl);
        return 'URI="http://$localIp:$port/seg/$sessionId/$segId.ts"';
      },
    );

    return playlist;
  }

  static String _trimPlaylistToLiveEdge(
    String playlist, {
    int maxSegments = 6,
  }) {
    if (playlist.contains('#EXT-X-STREAM-INF') ||
        !playlist.contains('#EXTINF')) {
      return playlist;
    }

    final lines = playlist.split('\n');
    final header = <String>[];
    final footer = <String>[];
    final blocks = <List<String>>[];
    var currentBlock = <String>[];
    var sawSegmentSection = false;

    bool isSegmentUri(String line) => line.isNotEmpty && !line.startsWith('#');
    bool isFooterLine(String line) =>
        line.startsWith('#EXT-X-ENDLIST') ||
        line.startsWith('#EXT-X-PRELOAD-HINT');

    for (final rawLine in lines) {
      final line = rawLine.trimRight();
      if (!sawSegmentSection) {
        if (line.startsWith('#EXTINF') ||
            line.startsWith('#EXT-X-BYTERANGE') ||
            line.startsWith('#EXT-X-DISCONTINUITY') ||
            line.startsWith('#EXT-X-PROGRAM-DATE-TIME') ||
            line.startsWith('#EXT-X-KEY') ||
            isSegmentUri(line)) {
          sawSegmentSection = true;
          currentBlock.add(line);
          if (isSegmentUri(line)) {
            blocks.add(List<String>.from(currentBlock));
            currentBlock.clear();
          }
        } else {
          header.add(line);
        }
        continue;
      }

      if (isFooterLine(line)) {
        if (currentBlock.isNotEmpty) {
          footer.addAll(currentBlock);
          currentBlock.clear();
        }
        footer.add(line);
        continue;
      }

      currentBlock.add(line);
      if (isSegmentUri(line)) {
        blocks.add(List<String>.from(currentBlock));
        currentBlock.clear();
      }
    }

    if (blocks.length <= maxSegments) {
      return playlist;
    }

    final keptBlocks = blocks.skip(blocks.length - maxSegments).toList();
    final mediaSequenceIndex = header.indexWhere(
      (line) => line.startsWith('#EXT-X-MEDIA-SEQUENCE:'),
    );
    if (mediaSequenceIndex != -1) {
      final value = int.tryParse(
        header[mediaSequenceIndex].split(':').last.trim(),
      );
      if (value != null) {
        final updatedValue = value + (blocks.length - maxSegments);
        header[mediaSequenceIndex] = '#EXT-X-MEDIA-SEQUENCE:$updatedValue';
      }
    }

    final rebuilt = <String>[
      ...header,
      for (final block in keptBlocks) ...block,
      ...footer,
    ];

    return rebuilt.join('\n');
  }

  static void _updateSegmentMappings(
    String playlist,
    String base,
    _ProxySession session,
  ) {
    playlist.replaceAllMapped(
      RegExp(r'^(?!#)(.+)$', multiLine: true),
      (match) {
        final line = match.group(1)!.trim();
        if (line.isEmpty) return line;
        final absoluteUrl = line.startsWith('http')
            ? line
            : Uri.parse(base).resolve(line).toString();
        final segId = _makeAssetId('seg', absoluteUrl);
        session.segmentUrls[segId] = absoluteUrl;
        session.latestLiveSegmentUrl = absoluteUrl;
        session.touchSegment(segId);
        return line;
      },
    );

    playlist.replaceAllMapped(
      RegExp(r'URI="([^"]+)"'),
      (match) {
        final uri = match.group(1)!;
        final absoluteUrl = uri.startsWith('http')
            ? uri
            : Uri.parse(base).resolve(uri).toString();
        final segId = _makeAssetId('key', absoluteUrl);
        session.segmentUrls[segId] = absoluteUrl;
        session.touchSegment(segId);
        return match.group(0)!;
      },
    );

    session.pruneCache();
  }

  static String _makeAssetId(String prefix, String absoluteUrl) {
    final encoded =
        base64Url.encode(utf8.encode(absoluteUrl)).replaceAll('=', '');
    return '${prefix}_$encoded';
  }

  static String? _segmentFileName(String? url) {
    if (url == null || url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.pathSegments.isEmpty) {
      return null;
    }
    return uri.pathSegments.last;
  }

  static String? _extractFirstVariantUrl(String playlist, String base) {
    final lines = playlist.split('\n');
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].trim().startsWith('#EXT-X-STREAM-INF')) {
        for (int j = i + 1; j < lines.length; j++) {
          final next = lines[j].trim();
          if (next.isNotEmpty && !next.startsWith('#')) {
            return next.startsWith('http')
                ? next
                : Uri.parse(base).resolve(next).toString();
          }
        }
      }
    }
    return null;
  }

  static Future<Response> _fetchAndStreamSegment(
      String segId, String url, _ProxySession session) async {
    try {
      var activeUrl = url;
      var response = await _getWithRetries(
        session,
        activeUrl,
        playlistUrl: session.lastPlaylistUrl,
      );
      if (_looksLikePlaylist(session.sourceUrl) &&
          (response.statusCode == 403 ||
              response.statusCode == 404 ||
              response.statusCode == 410)) {
        final recoveredUrl = await _recoverSegmentUrl(
          session,
          segId,
          activeUrl,
        );
        if (recoveredUrl != null && recoveredUrl != activeUrl) {
          print(
            '[PROXY] Segment URL refreshed | segId: $segId, oldUrl: $activeUrl, newUrl: $recoveredUrl',
          );
          activeUrl = recoveredUrl;
          response = await _getWithRetries(
            session,
            activeUrl,
            playlistUrl: session.lastPlaylistUrl,
          );
        }

        final latestSegmentUrl = session.latestLiveSegmentUrl;
        if (_isRecoverableSegmentFailure(response.statusCode) &&
            latestSegmentUrl != null &&
            latestSegmentUrl.isNotEmpty &&
            latestSegmentUrl != activeUrl) {
          print(
            '[PROXY] Refreshed segment still unavailable, retrying live edge | '
            'segId: $segId, failedUrl: $activeUrl, latestUrl: $latestSegmentUrl',
          );
          activeUrl = latestSegmentUrl;
          response = await _getWithRetries(
            session,
            activeUrl,
            playlistUrl: session.lastPlaylistUrl,
          );
        }
      }
      final contentType = response.headers['content-type'] ?? 'video/MP2T';
      if (response.statusCode == 200) {
        session.segmentCache[segId] = response.bodyBytes;
        session.segmentUrls[segId] = activeUrl;
        session.touchSegment(segId);
        session.pruneCache();
      }
      return Response(
        response.statusCode,
        body: response.bodyBytes,
        headers: {
          'Content-Type': contentType,
          'Access-Control-Allow-Origin': '*',
          'Cache-Control': 'no-store',
          'Connection': 'keep-alive',
        },
      );
    } catch (e) {
      return Response.internalServerError(body: 'Segment fetch error: $e');
    }
  }

  static Future<String?> _recoverSegmentUrl(
    _ProxySession session,
    String segId,
    String failedUrl,
  ) async {
    try {
      final refreshed = await _refreshLivePlaylist(session);
      if (!refreshed) {
        return null;
      }

      final failedName = _segmentFileName(failedUrl);
      if (failedName == null || failedName.isEmpty) {
        return session.latestLiveSegmentUrl;
      }

      for (final entry in session.segmentUrls.entries) {
        if (_segmentFileName(entry.value) == failedName) {
          session.segmentUrls[segId] = entry.value;
          session.touchSegment(segId);
          return entry.value;
        }
      }

      final latestSegmentUrl = session.latestLiveSegmentUrl;
      if (latestSegmentUrl != null &&
          latestSegmentUrl.isNotEmpty &&
          latestSegmentUrl != failedUrl) {
        print(
          '[PROXY] Falling forward to latest live segment | '
          'segId: $segId, failedUrl: $failedUrl, latestUrl: $latestSegmentUrl',
        );
        session.segmentUrls[segId] = latestSegmentUrl;
        session.touchSegment(segId);
        return latestSegmentUrl;
      }
    } catch (error) {
      print('[PROXY] Segment recovery failed | segId: $segId, error: $error');
    }
    return null;
  }

  static bool _isRecoverableSegmentFailure(int statusCode) {
    return statusCode == 403 || statusCode == 404 || statusCode == 410;
  }

  static Future<bool> _refreshLivePlaylist(_ProxySession session) async {
    if (!_looksLikePlaylist(session.sourceUrl)) {
      return false;
    }

    final headers = _buildHeaders(
      session,
      upstreamUrl: session.sourceUrl,
      playlistUrl: session.lastPlaylistUrl ?? session.sourceUrl,
    );

    final response = await _sendUpstreamRequest(
      session,
      session.sourceUrl,
      headers: headers,
    );
    if (response.statusCode != 200) {
      return false;
    }

    var playlist = utf8.decode(response.bodyBytes, allowMalformed: true);
    session.lastPlaylistUrl = response.effectiveUrl ?? session.sourceUrl;
    var base = session.lastPlaylistUrl!.substring(
      0,
      session.lastPlaylistUrl!.lastIndexOf('/') + 1,
    );

    if (playlist.contains('#EXT-X-STREAM-INF')) {
      final variantUrl = _extractFirstVariantUrl(playlist, base);
      if (variantUrl != null) {
        final variantHeaders = _buildHeaders(
          session,
          upstreamUrl: variantUrl,
          playlistUrl: session.lastPlaylistUrl,
        );
        final variantResp = await _sendUpstreamRequest(
          session,
          variantUrl,
          headers: variantHeaders,
        );
        if (variantResp.statusCode != 200) {
          return false;
        }
        playlist = utf8.decode(variantResp.bodyBytes, allowMalformed: true);
        session.lastPlaylistUrl = variantResp.effectiveUrl ?? variantUrl;
        base = session.lastPlaylistUrl!.substring(
          0,
          session.lastPlaylistUrl!.lastIndexOf('/') + 1,
        );
      }
    }

    _updateSegmentMappings(playlist, base, session);
    return true;
  }

  static Future<Response> _fetchAndStreamAsset(_ProxySession session) async {
    try {
      final response = await _getWithRetries(
        session,
        session.sourceUrl,
        playlistUrl: session.lastPlaylistUrl,
      );
      final contentType = response.headers['content-type'] ??
          _inferContentType(session.sourceUrl);
      return Response(
        response.statusCode,
        body: response.bodyBytes,
        headers: {
          'Content-Type': contentType,
          'Access-Control-Allow-Origin': '*',
          'Cache-Control': 'no-store',
          'Connection': 'keep-alive',
        },
      );
    } catch (e) {
      return Response.internalServerError(body: 'Asset fetch error: $e');
    }
  }

  static Future<_UpstreamResponse> _getWithRetries(
    _ProxySession session,
    String url, {
    String? playlistUrl,
  }) async {
    final attempts = _buildHeaderAttempts(
      session,
      upstreamUrl: url,
      playlistUrl: playlistUrl,
    );

    Object? lastError;
    for (var index = 0; index < attempts.length; index++) {
      final headers = attempts[index];
      print(
        '[PROXY] Upstream fetch | {url: $url, attempt: ${index + 1}, headers: $headers}',
      );
      try {
        final response = await _sendUpstreamRequest(
          session,
          url,
          headers: headers,
        );
        if (!_shouldRetryStatus(response.statusCode) ||
            index == attempts.length - 1) {
          return response;
        }
        print(
          '[PROXY] Upstream retry scheduled | {url: $url, status: ${response.statusCode}, attempt: ${index + 1}}',
        );
      } catch (error) {
        lastError = error;
        if (index == attempts.length - 1) rethrow;
        print(
          '[PROXY] Upstream retry scheduled | {url: $url, error: $error, attempt: ${index + 1}}',
        );
      }
    }

    throw lastError ?? StateError('Exhausted upstream retries for $url');
  }

  static Future<_UpstreamResponse> _sendUpstreamRequest(
    _ProxySession session,
    String url, {
    required Map<String, String> headers,
  }) async {
    final client = session.httpClient;
    final request = await client
        .getUrl(Uri.parse(url))
        .timeout(const Duration(seconds: 15));

    headers.forEach(request.headers.set);

    final response = await request.close().timeout(const Duration(seconds: 15));
    final bytes = await _readResponseBytes(response);
    final effectiveUrl = response.redirects.isNotEmpty
        ? response.redirects.last.location.toString()
        : url;

    final responseHeaders = <String, String>{};
    response.headers.forEach((key, values) {
      responseHeaders[key.toLowerCase()] = values.join(',');
    });

    return _UpstreamResponse(
      statusCode: response.statusCode,
      headers: responseHeaders,
      bodyBytes: bytes,
      effectiveUrl: effectiveUrl,
    );
  }

  static Future<Uint8List> _readResponseBytes(
      HttpClientResponse response) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  static Map<String, String> _buildHeaders(
    _ProxySession session, {
    String? upstreamUrl,
    String? playlistUrl,
    String? refererOverride,
    String? originOverride,
  }) {
    final headers = <String, String>{
      'Accept': '*/*',
      'Accept-Encoding': 'identity',
      'Accept-Language': 'en-US,en;q=0.9',
      'Connection': 'keep-alive',
      'User-Agent': _effectiveUserAgent(session),
    };

    final referer = refererOverride ??
        _resolveReferer(
          session,
          upstreamUrl: upstreamUrl,
          playlistUrl: playlistUrl,
        );
    final origin = originOverride ??
        _resolveOrigin(
          session,
          upstreamUrl: upstreamUrl,
          playlistUrl: playlistUrl,
          referer: referer,
        );

    if (referer != null && referer.isNotEmpty) {
      headers['Referer'] = referer;
    }
    if (origin != null && origin.isNotEmpty) {
      headers['Origin'] = origin;
    }

    return headers;
  }

  static List<Map<String, String>> _buildHeaderAttempts(
    _ProxySession session, {
    required String upstreamUrl,
    String? playlistUrl,
  }) {
    final defaultReferer = _resolveReferer(
      session,
      upstreamUrl: upstreamUrl,
      playlistUrl: playlistUrl,
    );
    final defaultOrigin = _resolveOrigin(
      session,
      upstreamUrl: upstreamUrl,
      playlistUrl: playlistUrl,
      referer: defaultReferer,
    );
    final upstreamOrigin = _originFromUrl(upstreamUrl);
    final sessionOrigin = _originFromUrl(session.referrer);
    final candidatePairs = <MapEntry<String?, String?>>[
      MapEntry(defaultReferer, defaultOrigin),
      MapEntry(playlistUrl, _originFromUrl(playlistUrl)),
      MapEntry(session.referrer, sessionOrigin),
      MapEntry(
        upstreamOrigin == null ? null : '$upstreamOrigin/',
        upstreamOrigin,
      ),
      const MapEntry(null, null),
    ];

    final results = <Map<String, String>>[];
    final seen = <String>{};
    for (final pair in candidatePairs) {
      final headers = _buildHeaders(
        session,
        upstreamUrl: upstreamUrl,
        playlistUrl: playlistUrl,
        refererOverride: pair.key,
        originOverride: pair.value,
      );
      final signature = jsonEncode(headers);
      if (seen.add(signature)) {
        results.add(headers);
      }
    }
    return results;
  }

  static String? _resolveReferer(
    _ProxySession session, {
    String? upstreamUrl,
    String? playlistUrl,
  }) {
    if (session.referrer != null && session.referrer!.isNotEmpty) {
      return session.referrer;
    }
    if (playlistUrl != null && playlistUrl.isNotEmpty) {
      return playlistUrl;
    }
    if (session.lastPlaylistUrl != null &&
        session.lastPlaylistUrl!.isNotEmpty) {
      return session.lastPlaylistUrl;
    }
    final origin = _originFromUrl(upstreamUrl);
    return origin == null ? null : '$origin/';
  }

  static String? _resolveOrigin(
    _ProxySession session, {
    String? upstreamUrl,
    String? playlistUrl,
    String? referer,
  }) {
    return _originFromUrl(referer) ??
        _originFromUrl(session.referrer) ??
        _originFromUrl(playlistUrl) ??
        _originFromUrl(session.lastPlaylistUrl) ??
        _originFromUrl(upstreamUrl);
  }

  static bool _shouldRetryStatus(int statusCode) {
    return statusCode == 401 ||
        statusCode == 403 ||
        statusCode == 404 ||
        statusCode == 429 ||
        statusCode >= 500;
  }

  static bool _looksLikePlaylist(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.m3u8') || lower.contains('.m3u');
  }

  static String _inferContentType(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.mp4')) return 'video/mp4';
    if (lower.contains('.ts')) return 'video/mp2t';
    if (lower.contains('.m3u8') || lower.contains('.m3u')) {
      return 'application/x-mpegURL';
    }
    return 'application/octet-stream';
  }

  static String? _originFromUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    return '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }

  static String _effectiveUserAgent(_ProxySession session) {
    final value = session.userAgent?.trim();
    if (value == null || value.isEmpty) {
      return _defaultUserAgent;
    }
    return value;
  }

  static Map<String, String> _playlistHeaders() => {
        'Content-Type': 'application/vnd.apple.mpegurl',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store, no-cache',
        'Connection': 'keep-alive',
      };

  static Middleware _corsMiddleware() {
    return (Handler inner) => (Request req) async {
          final response = await inner(req);
          return response.change(headers: {
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Methods': 'GET, OPTIONS',
          });
        };
  }

  static Future<void> stopProxy() async {
    await _server?.close(force: true);
    _server = null;
    for (final session in _sessions.values) {
      session.httpClient.close(force: true);
    }
    _sessions.clear();
  }

  static Future<String> _getLocalIp({String? preferredInterface}) async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      if (preferredInterface != null) {
        for (var iface in interfaces) {
          if (iface.name.toLowerCase() == preferredInterface.toLowerCase()) {
            for (var addr in iface.addresses) {
              if (!addr.isLoopback) return addr.address;
            }
          }
        }
      }
      for (var iface in interfaces) {
        for (var addr in iface.addresses) {
          if (!addr.isLoopback &&
              addr.type == InternetAddressType.IPv4 &&
              iface.name.toLowerCase() == 'wlan0') {
            return addr.address;
          }
        }
      }
      for (var iface in interfaces) {
        for (var addr in iface.addresses) {
          if (!addr.isLoopback &&
              addr.type == InternetAddressType.IPv4 &&
              iface.name.toLowerCase().contains('wlan')) {
            return addr.address;
          }
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }
}

// ─── SESSION MODEL ────────────────────────────────────────────────────────────
class _ProxySession {
  static const int _maxCachedSegments = 96;
  final String sourceUrl;
  final String? referrer;
  final String? userAgent;
  final HttpClient httpClient = HttpClient();
  String? lastPlaylistUrl;
  String? latestLiveSegmentUrl;

  // segId → absolute upstream URL
  final Map<String, String> segmentUrls = {};

  // segId → cached bytes
  final Map<String, Uint8List> segmentCache = {};
  final Map<String, Future<Response>> inFlightSegments = {};
  final List<String> _segmentOrder = <String>[];

  _ProxySession({
    required this.sourceUrl,
    this.referrer,
    this.userAgent,
  }) {
    httpClient.autoUncompress = false;
    httpClient.connectionTimeout = const Duration(seconds: 15);
    httpClient.idleTimeout = const Duration(minutes: 5);
    httpClient.maxConnectionsPerHost = 12;
    httpClient.userAgent = userAgent?.trim().isNotEmpty == true
        ? userAgent!.trim()
        : _defaultUserAgent;
  }

  void touchSegment(String segId) {
    _segmentOrder.remove(segId);
    _segmentOrder.add(segId);
  }

  void pruneCache() {
    while (_segmentOrder.length > _maxCachedSegments) {
      final evicted = _segmentOrder.removeAt(0);
      segmentUrls.remove(evicted);
      segmentCache.remove(evicted);
    }
  }
}

class _UpstreamResponse {
  const _UpstreamResponse({
    required this.statusCode,
    required this.headers,
    required this.bodyBytes,
    required this.effectiveUrl,
  });

  final int statusCode;
  final Map<String, String> headers;
  final Uint8List bodyBytes;
  final String? effectiveUrl;
}

const String _defaultUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
