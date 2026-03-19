import 'dart:async';
import 'dart:io';

import 'package:get/get.dart';
import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';

import '../routes/app_pages.dart';
import 'detail_view_model.dart';
import 'login_view_model.dart';

class MultiScreenViewModel extends GetxController {
  final LoginViewModel _loginViewModel = Get.find<LoginViewModel>();
  final DetailViewModel _detailViewModel = Get.find<DetailViewModel>();

  // BetterPlayerControllers for multi-screen view
  final List<BetterPlayerController?> videoControllers = List.filled(4, null);

  // Track which screens have initialized controllers
  final RxList<bool> videoPlayerControllersInitialized =
      RxList<bool>([false, false, false, false]);

  // Volume levels for each player (0 = muted)
  final RxList<int> videoPlayerVolumes = RxList<int>([0, 0, 0, 0]);

  // Current layout type
  final RxInt multiScreenType = 1.obs;

  // Selected edit screen index
  final RxInt selectedEditScreen = (-1).obs;

  // Stream URLs for each screen
  final List<String?> streamUrls = List.filled(4, null);

  // Loading states
  final RxList<bool> isLoading = RxList<bool>([false, false, false, false]);

  // Buffering states
  final RxList<bool> isBuffering = RxList<bool>([false, false, false, false]);

  // Metadata for each active slot
  final RxList<String> slotTitles = RxList<String>(['', '', '', '']);
  final RxList<String> slotCategories = RxList<String>(['', '', '', '']);
  final RxList<String> slotContentTypes =
      RxList<String>(['live tv', 'live tv', 'live tv', 'live tv']);
  final RxList<String> slotErrors = RxList<String>(['', '', '', '']);
  final List<Map<String, dynamic>?> _lastChannelRequests = List.filled(4, null);
  final List<Timer?> _startupTimeouts = List<Timer?>.filled(4, null);
  final List<List<String>> _candidateUrls =
      List<List<String>>.filled(4, <String>[], growable: false);
  final List<int> _candidateIndices = List<int>.filled(4, 0, growable: false);
  List<dynamic> _pickerPlaybackContext = const <dynamic>[];
  final RxString pickerContentType = 'live tv'.obs;

  @override
  void onClose() {
    disposeAllPlayers();
    super.onClose();
  }

  /// Initialize a player at the given index
  Future<void> initializePlayer({
    required int index,
    required String videoUrl,
    String? httpReferrer,
    String? httpUserAgent,
    String? title,
    String? category,
    String? contentType,
    List<String>? candidateUrls,
  }) async {
    if (index < 0 || index >= 4) return;

    final candidates = (candidateUrls == null || candidateUrls.isEmpty)
        ? <String>[videoUrl]
        : candidateUrls.toSet().toList();

    _lastChannelRequests[index] = {
      'videoUrl': videoUrl,
      'httpReferrer': httpReferrer,
      'httpUserAgent': httpUserAgent,
      'title': title,
      'category': category,
      'contentType': normalizeContentType(contentType),
      'candidateUrls': candidates,
    };
    _candidateUrls[index] = candidates;
    _candidateIndices[index] = 0;
    slotContentTypes[index] = normalizeContentType(contentType);
    slotErrors[index] = '';

    await _attemptCandidatePlayback(
      index: index,
      httpReferrer: httpReferrer,
      httpUserAgent: httpUserAgent,
      title: title,
      category: category,
    );
  }

  Future<void> _attemptCandidatePlayback({
    required int index,
    String? httpReferrer,
    String? httpUserAgent,
    String? title,
    String? category,
  }) async {
    final candidates = _candidateUrls[index];
    if (candidates.isEmpty || _candidateIndices[index] >= candidates.length) {
      slotErrors[index] = 'Stream unavailable\nTap Retry';
      isLoading[index] = false;
      isBuffering[index] = false;
      videoPlayerControllersInitialized[index] = false;
      showToast(
          title: 'Stream unavailable for ${title ?? 'channel'}', type: 'Error');
      return;
    }

    final candidateUrl = candidates[_candidateIndices[index]];
    debugPrint(
      '[MultiScreenViewModel] Attempting slot $index candidate '
      '${_candidateIndices[index] + 1}/${candidates.length} | url=$candidateUrl',
    );

    try {
      isLoading[index] = true;
      isBuffering[index] = false;
      videoPlayerControllersInitialized[index] = false;
      slotErrors[index] = '';

      await disposePlayer(index, clearRequest: false);

      final headers = <String, String>{
        'User-Agent': httpUserAgent ??
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
      };
      if (httpReferrer != null && httpReferrer.isNotEmpty) {
        headers['Referer'] = httpReferrer;
      }

      final reachable = await _probeStreamUrl(candidateUrl, headers);
      if (!reachable) {
        debugPrint(
            '[MultiScreenViewModel] Probe failed for slot $index url=$candidateUrl');
        await _tryNextCandidate(
          index: index,
          reason: 'URL probe failed',
          httpReferrer: httpReferrer,
          httpUserAgent: httpUserAgent,
          title: title,
          category: category,
        );
        return;
      }

      streamUrls[index] = candidateUrl;
      slotTitles[index] = title ?? '';
      slotCategories[index] = category ?? '';
      slotContentTypes[index] = normalizeContentType(
        _lastChannelRequests[index]?['contentType'],
      );

      final lowerUrl = candidateUrl.toLowerCase();
      BetterPlayerVideoFormat videoFormat = BetterPlayerVideoFormat.other;
      String? videoExtension;
      if (lowerUrl.contains('.m3u8')) {
        videoFormat = BetterPlayerVideoFormat.hls;
        videoExtension = 'm3u8';
      } else if (lowerUrl.contains('.ts')) {
        videoExtension = 'ts';
      } else if (lowerUrl.contains('.mp4')) {
        videoExtension = 'mp4';
      }
      final isLiveStream = slotContentTypes[index] == 'live tv';

      debugPrint(
        '[MultiScreenViewModel] Creating player for slot $index | '
        'format=$videoFormat extension=${videoExtension ?? 'other'} '
        'referrer=${httpReferrer ?? ''} contentType=${slotContentTypes[index]}',
      );

      final dataSource = BetterPlayerDataSource(
        BetterPlayerDataSourceType.network,
        candidateUrl,
        headers: headers,
        liveStream: isLiveStream,
        bufferingConfiguration: const BetterPlayerBufferingConfiguration(
          minBufferMs: 5000,
          maxBufferMs: 30000,
          bufferForPlaybackMs: 2500,
          bufferForPlaybackAfterRebufferMs: 5000,
        ),
        cacheConfiguration: const BetterPlayerCacheConfiguration(
          useCache: false,
        ),
        videoFormat: videoFormat,
        videoExtension: videoExtension,
      );

      final configuration = BetterPlayerConfiguration(
        autoPlay: true,
        looping: isLiveStream,
        aspectRatio: 16 / 9,
        fit: BoxFit.contain,
        handleLifecycle: false,
        autoDispose: false,
        controlsConfiguration: const BetterPlayerControlsConfiguration(
          showControls: false,
        ),
      );

      final controller = BetterPlayerController(configuration);
      controller.addEventsListener((event) {
        debugPrint(
          '[MultiScreenViewModel] Slot $index event=${event.betterPlayerEventType} '
          'candidate=${_candidateIndices[index] + 1}/${_candidateUrls[index].length}',
        );
        if (event.betterPlayerEventType == BetterPlayerEventType.initialized) {
          _startupTimeouts[index]?.cancel();
          videoPlayerControllersInitialized[index] = true;
          isLoading[index] = true;
          isBuffering[index] = false;
          slotErrors[index] = '';
        } else if (event.betterPlayerEventType ==
            BetterPlayerEventType.bufferingStart) {
          isBuffering[index] = true;
        } else if (event.betterPlayerEventType ==
            BetterPlayerEventType.bufferingEnd) {
          isBuffering[index] = false;
        } else if (event.betterPlayerEventType ==
            BetterPlayerEventType.exception) {
          final details = event.parameters?.toString() ?? 'Unknown error';
          debugPrint(
              '[MultiScreenViewModel] Slot $index playback exception: $details');
          unawaited(_tryNextCandidate(
            index: index,
            reason: details,
            httpReferrer: httpReferrer,
            httpUserAgent: httpUserAgent,
            title: title,
            category: category,
          ));
        }
      });

      _startupTimeouts[index]?.cancel();
      _startupTimeouts[index] = Timer(const Duration(seconds: 12), () {
        if (!videoPlayerControllersInitialized[index]) {
          unawaited(_tryNextCandidate(
            index: index,
            reason: 'Playback timed out',
            httpReferrer: httpReferrer,
            httpUserAgent: httpUserAgent,
            title: title,
            category: category,
          ));
        }
      });

      await controller.setupDataSource(dataSource);
      controller.setVolume(videoPlayerVolumes[index] / 100);
      videoControllers[index] = controller;

      debugPrint(
          '[MultiScreenViewModel] Player $index initialized successfully');
    } catch (e) {
      debugPrint('[MultiScreenViewModel] Error initializing player $index: $e');
      await _tryNextCandidate(
        index: index,
        reason: '$e',
        httpReferrer: httpReferrer,
        httpUserAgent: httpUserAgent,
        title: title,
        category: category,
      );
    }
  }

  Future<void> _tryNextCandidate({
    required int index,
    required String reason,
    String? httpReferrer,
    String? httpUserAgent,
    String? title,
    String? category,
  }) async {
    _startupTimeouts[index]?.cancel();
    debugPrint(
      '[MultiScreenViewModel] Candidate failed for slot $index | '
      'reason=$reason currentCandidate=${_candidateIndices[index] + 1}/${_candidateUrls[index].length}',
    );

    await disposePlayer(index, clearRequest: false);
    _candidateIndices[index] = _candidateIndices[index] + 1;

    if (_candidateIndices[index] < _candidateUrls[index].length) {
      await _attemptCandidatePlayback(
        index: index,
        httpReferrer: httpReferrer,
        httpUserAgent: httpUserAgent,
        title: title,
        category: category,
      );
      return;
    }

    slotErrors[index] = 'Stream unavailable\nTap Retry';
    if (reason.isNotEmpty) {
      debugPrint(
          '[MultiScreenViewModel] All candidates failed for slot $index | lastReason=$reason');
    }
    isLoading[index] = false;
    isBuffering[index] = false;
    videoPlayerControllersInitialized[index] = false;
    showToast(
      title:
          '${title ?? 'Channel'} unavailable. Try again or pick another stream.',
      type: 'Error',
    );
  }

  List<String> _buildLiveCandidateUrls({
    required String primaryUrl,
    dynamic selectedChannel,
  }) {
    final candidates = <String>[primaryUrl];

    if (selectedChannel == null) {
      return candidates.toSet().toList();
    }

    final loginType = _loginViewModel.userProfileInformation.value?.loginType;
    if (loginType == 'api') {
      final streamId = selectedChannel.streamId?.toString();
      if (streamId != null && streamId.isNotEmpty) {
        final serverUrl =
            _loginViewModel.userProfileInformation.value?.url ?? '';
        final userName =
            _loginViewModel.userProfileInformation.value?.userName ?? '';
        final password =
            _loginViewModel.userProfileInformation.value?.password ?? '';
        final liveBaseUrl = '$serverUrl/live/$userName/$password/$streamId';
        candidates.add('$liveBaseUrl.m3u8');
        candidates.add('$liveBaseUrl.ts');
        candidates.add('$liveBaseUrl.mp4');
      }
    } else {
      final m3uUrl = selectedChannel.m3uPlayUrl?.toString();
      if (m3uUrl != null && m3uUrl.isNotEmpty) {
        candidates.add(m3uUrl);
      }
    }

    return candidates.toSet().toList();
  }

  String normalizeContentType(dynamic value) {
    final raw = value?.toString().toLowerCase().trim() ?? '';
    if (raw.contains('series')) {
      return 'series';
    }
    if (raw.contains('movie')) {
      return 'movies';
    }
    return 'live tv';
  }

  void setPickerContext(List<dynamic> playbackContext) {
    _pickerPlaybackContext = List<dynamic>.from(playbackContext);
    pickerContentType.value = normalizeContentType(
      playbackContext.length > 3 ? playbackContext[3] : null,
    );
  }

  Map<String, dynamic> _pickerRouteArguments({
    required int index,
    String? whichScreen,
  }) {
    return <String, dynamic>{
      'slotIndex': index,
      'whichScreen': whichScreen,
      'contentType': pickerContentType.value,
      'playbackContext': _pickerPlaybackContext,
    };
  }

  List<String> _buildSeriesEpisodeUrls(dynamic selectedItem) {
    final profile = _loginViewModel.userProfileInformation.value;
    final episodes = selectedItem?.videoAllDetail?.episodes;
    if (profile == null || episodes is! Map || episodes.isEmpty) {
      return const <String>[];
    }

    dynamic selectedEpisode;
    final preferredSeason =
        _loginViewModel.seasonList[_loginViewModel.selectedSeasonIndex.value];
    if (preferredSeason != null) {
      final preferredEpisodes = episodes['$preferredSeason'];
      if (preferredEpisodes is List && preferredEpisodes.isNotEmpty) {
        selectedEpisode = preferredEpisodes.first;
      }
    }

    if (selectedEpisode == null) {
      for (final value in episodes.values) {
        if (value is List && value.isNotEmpty) {
          selectedEpisode = value.first;
          break;
        }
      }
    }

    final episodeId = selectedEpisode?.id?.toString() ?? '';
    if (episodeId.isEmpty) {
      return const <String>[];
    }

    final extension = selectedEpisode?.containerExtension?.toString();
    final safeExt =
        (extension == null || extension.isEmpty || extension == 'null')
            ? 'mp4'
            : extension;
    final baseUrl =
        '${profile.url}/series/${profile.userName}/${profile.password}/$episodeId';

    return [
      '$baseUrl.$safeExt',
    ].toSet().toList();
  }

  Future<dynamic> _ensureSeriesPlaybackItem({
    required String category,
    required dynamic selectedItem,
  }) async {
    final seriesItems = _loginViewModel.seriesDetailAllData[category];
    if (seriesItems == null || seriesItems.isEmpty) {
      return selectedItem;
    }

    final seriesIndex = seriesItems.indexWhere(
      (item) => item.streamId.toString() == selectedItem.streamId.toString(),
    );
    if (seriesIndex < 0) {
      return selectedItem;
    }

    final currentItem = seriesItems[seriesIndex];
    if (currentItem.videoAllDetail?.episodes != null) {
      return currentItem;
    }

    final profile = _loginViewModel.userProfileInformation.value;
    if (profile == null) {
      return currentItem;
    }

    final result = await _detailViewModel.seriesAllDetailApiCalling(
      url: profile.url,
      password: profile.password,
      userName: profile.userName,
      action: 'get_series_info',
      series_id: currentItem.streamId,
      index: seriesIndex,
      key: category,
    );

    if (result != 1) {
      debugPrint(
        '[MultiScreenViewModel] Failed to load series details | '
        'category=$category index=$seriesIndex streamId=${currentItem.streamId}',
      );
    }

    return _loginViewModel.seriesDetailAllData[category]![seriesIndex];
  }

  Future<void> initializeSelection({
    required int index,
    required String contentType,
    required dynamic selectedItem,
    required String category,
  }) async {
    final normalizedType = normalizeContentType(contentType);
    late final String videoUrl;
    late final List<String> candidateUrls;
    String? httpReferrer;
    String? httpUserAgent;

    if (normalizedType == 'live tv') {
      videoUrl = _loginViewModel.buildStreamUrl(
        streamId: selectedItem.streamId,
        m3uPlayUrl: selectedItem.m3uPlayUrl,
        streamType: 'live tv',
      );
      candidateUrls = _buildLiveCandidateUrls(
        primaryUrl: videoUrl,
        selectedChannel: selectedItem,
      );
      httpReferrer = selectedItem.httpReferrer?.toString();
      httpUserAgent = selectedItem.httpUserAgent?.toString();
    } else if (normalizedType == 'movies') {
      candidateUrls = _loginViewModel.buildMovieStreamUrls(
        streamId: selectedItem.streamId.toString(),
        extension: selectedItem.extension?.toString(),
      );
      videoUrl = candidateUrls.first;
    } else {
      final seriesItem = await _ensureSeriesPlaybackItem(
        category: category,
        selectedItem: selectedItem,
      );
      candidateUrls = _buildSeriesEpisodeUrls(seriesItem);
      if (candidateUrls.isEmpty) {
        slotErrors[index] = 'Episode unavailable\nPick another series';
        showToast(
          title: 'No playable episode found for ${selectedItem.name}',
          type: 'Error',
        );
        return;
      }
      videoUrl = candidateUrls.first;
    }

    await switchChannel(
      index: index,
      videoUrl: videoUrl,
      title: selectedItem.name?.toString(),
      category: category,
      httpReferrer: httpReferrer,
      httpUserAgent: httpUserAgent,
      contentType: normalizedType,
      candidateUrls: candidateUrls,
    );
  }

  Future<bool> _probeStreamUrl(String url, Map<String, String> headers) async {
    HttpClient? client;
    try {
      final uri = Uri.parse(url);
      client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final request =
          await client.openUrl('HEAD', uri).timeout(const Duration(seconds: 5));
      headers.forEach(request.headers.set);
      final response =
          await request.close().timeout(const Duration(seconds: 5));
      debugPrint(
        '[MultiScreenViewModel] HEAD probe | url=$url status=${response.statusCode}',
      );
      if (response.statusCode >= 200 && response.statusCode < 400) {
        return true;
      }

      final fallbackRequest =
          await client.getUrl(uri).timeout(const Duration(seconds: 5));
      headers.forEach(fallbackRequest.headers.set);
      fallbackRequest.headers.set(HttpHeaders.rangeHeader, 'bytes=0-128');
      final fallbackResponse =
          await fallbackRequest.close().timeout(const Duration(seconds: 5));
      debugPrint(
        '[MultiScreenViewModel] GET probe | url=$url status=${fallbackResponse.statusCode}',
      );
      return fallbackResponse.statusCode >= 200 &&
          fallbackResponse.statusCode < 400;
    } catch (e) {
      debugPrint(
          '[MultiScreenViewModel] Stream probe failed | url=$url error=$e');
      return false;
    } finally {
      client?.close(force: true);
    }
  }

  Future<void> retrySlot(int index) async {
    if (index < 0 || index >= 4) return;
    final request = _lastChannelRequests[index];
    if (request == null) return;

    _candidateIndices[index] = 0;
    slotErrors[index] = '';
    await _attemptCandidatePlayback(
      index: index,
      httpReferrer: request['httpReferrer'] as String?,
      httpUserAgent: request['httpUserAgent'] as String?,
      title: request['title'] as String?,
      category: request['category'] as String?,
    );
  }

  Future<void> switchChannel({
    required int index,
    required String videoUrl,
    String? title,
    String? category,
    String? httpReferrer,
    String? httpUserAgent,
    String? contentType,
    List<String>? candidateUrls,
  }) async {
    debugPrint(
      '[MultiScreenViewModel] Switching slot $index to channel | '
      'title=${title ?? ''} category=${category ?? ''} url=$videoUrl',
    );
    await initializePlayer(
      index: index,
      videoUrl: videoUrl,
      httpReferrer: httpReferrer,
      httpUserAgent: httpUserAgent,
      title: title,
      category: category,
      contentType: contentType,
      candidateUrls: candidateUrls,
    );
  }

  /// Dispose a specific player
  Future<void> disposePlayer(int index, {bool clearRequest = true}) async {
    if (index < 0 || index >= 4) return;

    try {
      _startupTimeouts[index]?.cancel();
      _startupTimeouts[index] = null;
      final controller = videoControllers[index];
      if (controller != null) {
        await controller.pause();
        controller.dispose();
        videoControllers[index] = null;
      }
      videoPlayerControllersInitialized[index] = false;
      isLoading[index] = false;
      isBuffering[index] = false;
      streamUrls[index] = null;
      slotTitles[index] = '';
      slotCategories[index] = '';
      slotContentTypes[index] = 'live tv';
      if (clearRequest) {
        slotErrors[index] = '';
        _lastChannelRequests[index] = null;
        _candidateUrls[index] = <String>[];
        _candidateIndices[index] = 0;
      }
    } catch (e) {
      debugPrint('[MultiScreenViewModel] Error disposing player $index: $e');
    }
  }

  /// Dispose all players
  Future<void> disposeAllPlayers() async {
    for (int i = 0; i < 4; i++) {
      await disposePlayer(i);
    }
  }

  /// Pause all players
  Future<void> pauseAllPlayers() async {
    for (final controller in videoControllers) {
      if (controller != null) {
        await controller.pause();
      }
    }
  }

  /// Resume all players
  Future<void> resumeAllPlayers() async {
    for (final controller in videoControllers) {
      if (controller != null) {
        await controller.play();
      }
    }
  }

  /// Reset all values
  void resetAllValues() {
    disposeAllPlayers();
    multiScreenType.value = 1;
    for (int i = 0; i < 4; i++) {
      videoPlayerVolumes[i] = 0;
      isLoading[i] = false;
      isBuffering[i] = false;
      videoPlayerControllersInitialized[i] = false;
      slotTitles[i] = '';
      slotCategories[i] = '';
      slotContentTypes[i] = 'live tv';
    }
  }

  /// Placeholder tap handler - opens category selection
  void onTapPlaceholder(
      {required int index, String? whichScreen, BuildContext? context}) {
    debugPrint('[MultiScreenViewModel] Placeholder $index tapped');
    Get.toNamed(
      Routes.showLiveTvCategoriesView,
      arguments: _pickerRouteArguments(index: index, whichScreen: whichScreen),
    );
  }

  /// Full screen tap handler
  void onTapFullScreen(
      {required int index, String? whichScreen, BuildContext? context}) {
    final hasActiveStream =
        index >= 0 && index < streamUrls.length && streamUrls[index] != null;
    debugPrint(
      '[MultiScreenViewModel] Active slot $index tapped | '
      'hasStream=$hasActiveStream title=${slotTitles[index]} url=${streamUrls[index] ?? ''}',
    );
    Get.toNamed(
      Routes.showLiveTvCategoriesView,
      arguments: _pickerRouteArguments(index: index, whichScreen: whichScreen),
    );
  }

  /// Selected layout handler
  void selectedLayout(int type, dynamic data, BuildContext context) {
    debugPrint('[MultiScreenViewModel] Selected layout type: $type');
    multiScreenType.value = type;
    Get.toNamed(Routes.multiScreenView, arguments: ["multiScreen", data]);
  }

  /// Update volume for a player and apply to controller
  void updateVolume(int index, int volume) {
    if (index < 0 || index >= 4) return;
    videoPlayerVolumes[index] = volume;
    final controller = videoControllers[index];
    if (controller != null) {
      controller.setVolume(volume / 100);
    }
  }

  /// Alias for videoControllers to maintain compatibility
  List<BetterPlayerController?> get betterPlayerControllers => videoControllers;

  /// Initialize method with expected signature from views
  Future<void> initialize({
    required String videoPath,
    required int index,
    bool? type,
    String? whichScreen,
    BuildContext? context,
    List? selectedLiveTvList,
    int? selectedVideoIndex,
    bool? firstTime,
  }) async {
    final dynamic selectedChannel = selectedLiveTvList != null &&
            selectedVideoIndex != null &&
            selectedVideoIndex >= 0 &&
            selectedVideoIndex < selectedLiveTvList.length
        ? selectedLiveTvList[selectedVideoIndex]
        : null;

    await switchChannel(
      index: index,
      videoUrl: videoPath,
      title: selectedLiveTvList != null &&
              selectedVideoIndex != null &&
              selectedVideoIndex >= 0 &&
              selectedVideoIndex < selectedLiveTvList.length
          ? selectedLiveTvList[selectedVideoIndex].name?.toString()
          : null,
      category: selectedLiveTvList != null &&
              selectedLiveTvList.isNotEmpty &&
              selectedLiveTvList.first.categoryName != null
          ? selectedLiveTvList.first.categoryName.toString()
          : null,
      httpReferrer: selectedChannel?.httpReferrer?.toString(),
      httpUserAgent: selectedChannel?.httpUserAgent?.toString(),
      contentType: 'live tv',
      candidateUrls: _buildLiveCandidateUrls(
        primaryUrl: videoPath,
        selectedChannel: selectedChannel,
      ),
    );
  }
}
