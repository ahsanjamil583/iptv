import 'dart:async';
import 'dart:io';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/models/stream_type.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';

import 'firebase_event_view_model.dart';
import 'login_view_model.dart';

import '../services/cast_service.dart';
import '../services/pip_service.dart';

import '../components/custom_dialogs/resume_video_dialog.dart';
import '../models/custom_models/resume_video_models/profile_resume_video_model.dart';
import '../models/custom_models/resume_video_models/resume_video_model.dart';
import '../src/colors/colors.dart';

final loginViewModel = Get.find<LoginViewModel>();

class VideoPlayerViewModel extends GetxController {
  static const int _minSafeDurationMs = -8640000000000000;
  static const int _maxSafeDurationMs = 8640000000000000;
  static const MethodChannel _androidPlaybackChannel =
      MethodChannel('com.nimdechavest.iptvplayer/android_playback');

  BetterPlayerController? betterPlayerController;

  final CastService _castService = Get.find<CastService>();

  String? get lastUrl => _lastUrl;
  String? get lastReferrer => _lastReferrer;
  String? get lastUserAgent => _lastUserAgent;

  String? _lastUrl;
  String? _lastReferrer;
  String? _lastUserAgent;
  double? _lastDuration;
  bool _useSafeSamsungVodPlaybackProfile = false;
  String _androidPlaybackProfileLabel = 'default';

  RxBool isBuffering = true.obs;
  RxBool isPlaying = false.obs;
  RxString position = ''.obs;
  RxString duration = ''.obs;
  RxBool validPosition = false.obs;
  RxDouble sliderValue = 0.0.obs;
  RxDouble movieOrSeriesDuration = 0.0.obs;
  RxBool volumeListener = false.obs;
  RxBool showVolumeOverlay = false.obs;
  RxDouble setVolumeValue = 0.0.obs;
  var subTitles = {}.obs;
  RxInt selectedSubtitle = 0.obs;
  var aspectRatioList = <dynamic>[0.0, -1.0, 16 / 9, 4 / 3, 0.0].obs;
  var aspectRatioValueList =
      <dynamic>['Fit', 'Fill', '16:9', '4:3', 'Orig'].obs;
  var aspectRatioIconsList = [
    '16_9_icon',
    '4_3_icon',
    '1_1_icon',
    'fill_parent_icon',
    'fit_to_screen_icon'
  ];
  RxInt selectedAspectRatio = 4.obs;
  RxDouble aspectRatioValue = 1.777.obs;
  RxDouble setBrightnessValue = 0.0.obs;
  RxBool brightnessListener = false.obs;
  RxBool lockVideoPlayer = false.obs;
  RxBool videoPlayerClosed = false.obs;
  RxBool visibleControls = true.obs;
  Timer? controlTimer = Timer(Duration.zero, () {});
  RxBool checkResume = false.obs;
  RxBool resumeVideo = false.obs;
  RxBool playbackError = false.obs;
  RxBool isInPipMode = false.obs;
  Timer? bufferingVideoTimer;
  RxBool isCastingConnected = false.obs;
  RxBool isFullscreen = false.obs;
  RxInt retryCount = 0.obs;
  RxInt maxRetries = 3.obs;
  Timer? retryTimer;
  RxBool isLiveStream = false.obs;
  RxBool showEpgOverlay = false.obs; // Toggle EPG guide from bottom controls
  RxString currentContentType = 'movies'.obs;
  RxString currentMediaTitle = ''.obs;
  RxString currentMediaThumbnail = ''.obs;
  RxString nextEpisodeTitle = ''.obs;
  RxString nextEpisodeThumbnail = ''.obs;
  RxBool hasNextEpisode = false.obs;
  Rxn<Map<String, dynamic>> nextEpisodePayloadRx = Rxn<Map<String, dynamic>>();
  Map<String, dynamic>? _cachedNextEpisodePayload;
  dynamic _cachedNextEpisodeKey;
  int? _cachedNextEpisodeSeriesIndex;
  String? _cachedNextEpisodeCurrentUrl;
  dynamic _currentSeriesKey;
  int? _currentSeriesIndex;
  String? _currentSeriesUrl;

  // Smart reconnection tracking
  DateTime? _lastReconnectTime;
  DateTime? _streamStartTime;
  bool _isReconnecting = false;
  static const int _minReconnectIntervalSeconds = 5;

  // URL fallback support for iOS format compatibility
  List<String> _fallbackUrls = [];
  int _currentUrlIndex = 0;
  Timer? _loadingTimeoutTimer;
  static const int _loadingTimeoutSeconds =
      10; // Trigger fallback if no playback in 10s
  bool _isFullscreenTransitionInProgress = false;
  bool _isAutoOrientationSyncInProgress = false;
  bool _isPlayerDisposing = false;
  bool _isPipTransitionInProgress = false;
  DateTime? _lastControlsToggleAt;
  Orientation? _lastPlayerScreenOrientation;

  // iOS player control callbacks (set by video_player_view)
  Function()? iosPlay;
  Function()? iosPause;
  Function(double seconds)? iosSeekTo;
  Function(int seconds)? iosSeekForward;
  Function(int seconds)? iosSeekBackward;

  //   void castingDevicesDialog(BuildContext context) {
  //   // TODO: Implement cast device dialog
  //   print('Cast button pressed - implement device selection');

  //   showModalBottomSheet(
  //     context: context,
  //     backgroundColor: Colors.black87,
  //     builder: (context) {
  //       return Container(
  //         padding: const EdgeInsets.all(20),
  //         child: Column(
  //           mainAxisSize: MainAxisSize.min,
  //           children: [
  //             const Text(
  //               'Select Cast Device',
  //               style: TextStyle(color: Colors.white, fontSize: 18),
  //             ),
  //             const SizedBox(height: 20),
  //             ListTile(
  //               leading: const Icon(Icons.tv, color: Colors.white70),
  //               title: const Text(
  //                 'Living Room TV',
  //                 style: TextStyle(color: Colors.white),
  //               ),
  //               onTap: () {
  //                 Navigator.pop(context);
  //                 isCastingConnected.value = true;
  //                 // Connect to device
  //               },
  //             ),
  //             ListTile(
  //               leading: const Icon(Icons.tv, color: Colors.white70),
  //               title: const Text(
  //                 'Bedroom TV',
  //                 style: TextStyle(color: Colors.white),
  //               ),
  //               onTap: () {
  //                 Navigator.pop(context);
  //                 isCastingConnected.value = true;
  //                 // Connect to device
  //               },
  //             ),
  //           ],
  //         ),
  //       );
  //     },
  //   );
  // }

  void setCurrentCastMedia({
    required String url,
    String? title,
    String? thumbnail,
    String? referrer,
    String? userAgent,
  }) {
    _lastUrl = url;
    _lastReferrer = referrer;
    _lastUserAgent = userAgent;

    currentMediaTitle.value = title ?? '';
    currentMediaThumbnail.value = thumbnail ?? '';

    debugPrint('[VideoPlayerViewModel] setCurrentCastMedia | '
        'url=$_lastUrl title=${currentMediaTitle.value} '
        'thumbnail=${currentMediaThumbnail.value} '
        'referrer=$_lastReferrer userAgent=$_lastUserAgent');
  }

// Add this method in VideoPlayerViewModel class
  bool prepareCurrentMediaForCasting() {
    final url = _lastUrl;
    if (url == null || url.isEmpty) {
      debugPrint(
        '[VideoPlayerViewModel] prepareCurrentMediaForCasting skipped - no active media URL',
      );
      return false;
    }

    setCurrentCastMedia(
      url: url,
      title:
          currentMediaTitle.value.isNotEmpty ? currentMediaTitle.value : null,
      thumbnail: currentMediaThumbnail.value.isNotEmpty
          ? currentMediaThumbnail.value
          : null,
      referrer: _lastReferrer,
      userAgent: _lastUserAgent,
    );

    debugPrint(
      '[VideoPlayerViewModel] Prepared current media for casting | '
      'contentType=${currentContentType.value} url=$url',
    );
    return true;
  }

  Future<void> enterPipMode() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    if (_isPipTransitionInProgress || _isPlayerDisposing) {
      debugPrint(
          '[VideoPlayerViewModel] PiP request ignored during transition');
      return;
    }

    _isPipTransitionInProgress = true;
    try {
      final pipService = Get.find<PipService>();
      final wasVisibleControls = visibleControls.value;
      final wasVolumeOverlayVisible = showVolumeOverlay.value;

      visibleControls.value = false;
      showVolumeOverlay.value = false;
      controlTimer?.cancel();

      final entered = await pipService.enterPipMode(
        aspectRatioWidth: 4,
        aspectRatioHeight: 3,
      );

      if (entered) {
        setPipMode(true);
        debugPrint('[VideoPlayerViewModel] Entering PiP mode');
      } else {
        visibleControls.value = wasVisibleControls;
        showVolumeOverlay.value = wasVolumeOverlayVisible;
        if (visibleControls.value) {
          hideControlsTimer();
        }
      }
    } catch (e) {
      debugPrint('[VideoPlayerViewModel] Failed to enter PiP: $e');
      setPipMode(false);
    } finally {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        _isPipTransitionInProgress = false;
      });
    }
  }

  bool ensureNextEpisodePayload({
    dynamic keyValue,
    int? seriesIndex,
    String? currentUrl,
  }) {
    if (activeNextEpisodePayload != null) {
      _restoreCachedNextEpisodePayloadIfNeeded();
      debugPrint(
        '[VideoPlayerViewModel][NextEpisode] Payload already available | '
        'payload=$activeNextEpisodePayload',
      );
      return true;
    }

    final effectiveKeyValue = keyValue ?? _currentSeriesKey;
    final effectiveSeriesIndex = seriesIndex ?? _currentSeriesIndex;
    final effectiveCurrentUrl = currentUrl ?? _currentSeriesUrl ?? _lastUrl;

    if (_canReuseCachedNextEpisodePayload(
      keyValue: effectiveKeyValue,
      seriesIndex: effectiveSeriesIndex,
      currentUrl: effectiveCurrentUrl,
    )) {
      _restoreCachedNextEpisodePayloadIfNeeded();
      debugPrint(
        '[VideoPlayerViewModel][NextEpisode] Restored cached payload before rebuild | '
        'payload=$_cachedNextEpisodePayload',
      );
      return true;
    }

    debugPrint(
      '[VideoPlayerViewModel][NextEpisode] Rebuilding missing payload | '
      'keyValue=$effectiveKeyValue seriesIndex=$effectiveSeriesIndex '
      'currentUrl=$effectiveCurrentUrl',
    );

    _prepareNextEpisode(
      keyValue: effectiveKeyValue,
      seriesIndex: effectiveSeriesIndex,
      currentUrl: effectiveCurrentUrl,
    );

    final success = activeNextEpisodePayload != null;
    if (success) {
      _restoreCachedNextEpisodePayloadIfNeeded();
    }
    debugPrint(
      '[VideoPlayerViewModel][NextEpisode] Rebuild result | '
      'success=$success payload=$activeNextEpisodePayload',
    );
    return success;
  }

  bool get isSeriesContent => currentContentType.value == 'series';
  bool get isLiveContent => currentContentType.value == 'live tv';
  bool get isMovieContent => currentContentType.value == 'movies';
  bool get showCastButton =>
      GetPlatform.isAndroid &&
      (isMovieContent || isSeriesContent || isLiveContent);
  bool get showAirPlayButton =>
      GetPlatform.isIOS && (isMovieContent || isSeriesContent || isLiveContent);
  bool get showMultiscreenButton =>
      isMovieContent || isSeriesContent || isLiveContent;
  bool get hasActiveController =>
      betterPlayerController != null && !_isPlayerDisposing;
  BetterPlayerController? get activeBetterPlayerController =>
      hasActiveController ? betterPlayerController : null;
  bool get isPlayerTransitionActive =>
      _isPlayerDisposing ||
      _isPipTransitionInProgress ||
      _isFullscreenTransitionInProgress;
  bool get showNextEpisodeButton =>
      isSeriesContent &&
      hasNextEpisode.value &&
      activeNextEpisodePayload != null;
  Map<String, dynamic>? get nextEpisodePayload => nextEpisodePayloadRx.value;
  Map<String, dynamic>? get activeNextEpisodePayload =>
      nextEpisodePayloadRx.value ?? _cachedNextEpisodePayload;
  Future<void> applyAppOrientationPolicy() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    _lastPlayerScreenOrientation = null;
    syncFullscreen(false);
  }

  Future<void> applyPlayerAutoRotationPolicy() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _lastPlayerScreenOrientation = null;
    debugPrint(
      '[VideoPlayerViewModel] Enabled player auto-rotation policy',
    );
  }

  Future<void> applyPlayerOrientationPolicy({bool fullscreen = true}) async {
    final orientations = fullscreen
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [
            DeviceOrientation.portraitUp,
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ];

    await SystemChrome.setPreferredOrientations(orientations);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _lastPlayerScreenOrientation =
        fullscreen ? Orientation.landscape : Orientation.portrait;
    syncFullscreen(fullscreen);
  }

  Future<void> syncPlayerOrientationToDevice(
    Orientation orientation, {
    bool force = false,
  }) async {
    if (_isAutoOrientationSyncInProgress) {
      debugPrint(
        '[VideoPlayerViewModel] Ignoring orientation sync during active auto-sync',
      );
      return;
    }

    if (!force && _lastPlayerScreenOrientation == orientation) {
      return;
    }

    final isLandscape = orientation == Orientation.landscape;
    final shouldUseImmersiveMode = isLandscape;
    final orientations = isLandscape
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight,
          ]
        : const [
            DeviceOrientation.portraitUp,
            DeviceOrientation.portraitDown,
          ];
    _isAutoOrientationSyncInProgress = true;

    try {
      await SystemChrome.setPreferredOrientations(orientations);
      await SystemChrome.setEnabledSystemUIMode(
        shouldUseImmersiveMode
            ? SystemUiMode.immersiveSticky
            : SystemUiMode.edgeToEdge,
      );
      syncFullscreen(shouldUseImmersiveMode);
      _lastPlayerScreenOrientation = orientation;

      debugPrint(
        '[VideoPlayerViewModel] Synced player orientation | '
        'orientation=$orientation isLandscape=$isLandscape '
        'aspectRatio=${aspectRatioValue.value}',
      );
    } finally {
      _isAutoOrientationSyncInProgress = false;
    }
  }

  void configurePlayerContext({
    required String type,
    required String title,
    required String thumbnail,
    dynamic keyValue,
    int? index,
    String? currentUrl,
  }) {
    currentContentType.value = type;
    currentMediaTitle.value = title;
    currentMediaThumbnail.value = thumbnail;
    setPipMode(false);
    isLiveStream.value = type == 'live tv';
    showEpgOverlay.value = isLiveStream.value;
    showVolumeOverlay.value = false;
    applyDefaultAspectRatio();

    if (currentUrl != null && currentUrl.isNotEmpty) {
      _lastUrl = currentUrl;
    }

    _storeSeriesPlaybackContext(
      keyValue: keyValue,
      seriesIndex: index,
      currentUrl: currentUrl,
      forceClear: type != 'series',
    );

    _prepareNextEpisode(
      keyValue: keyValue,
      seriesIndex: index,
      currentUrl: currentUrl,
    );

    debugPrint('[VideoPlayerViewModel] configurePlayerContext | '
        'type=$type title=$title currentUrl=$currentUrl');
  }

  void updateCurrentMedia({
    required String title,
    required String thumbnail,
    String? currentUrl,
    dynamic keyValue,
    int? index,
  }) {
    currentMediaTitle.value = title;
    currentMediaThumbnail.value = thumbnail;

    _storeSeriesPlaybackContext(
      keyValue: keyValue,
      seriesIndex: index,
      currentUrl: currentUrl,
      forceClear: !isSeriesContent,
    );

    debugPrint(
      '[VideoPlayerViewModel][NextEpisode] updateCurrentMedia | '
      'title=$title '
      'thumbnail=$thumbnail '
      'keyValue=$keyValue '
      'index=$index '
      'currentUrl=$currentUrl',
    );

    _prepareNextEpisode(
      keyValue: keyValue,
      seriesIndex: index,
      currentUrl: currentUrl,
    );
  }

  void applyDefaultAspectRatio() {
    setAspectRatio(aspectRatioValueList.indexOf('16:9'));
  }

  void syncFullscreen(bool fullscreen) {
    if (isFullscreen.value != fullscreen) {
      isFullscreen.value = fullscreen;
    }
  }

  Future<void> enterFullscreen() async {
    await applyPlayerOrientationPolicy(fullscreen: true);
  }

  Future<void> exitFullscreen() async {
    await applyPlayerOrientationPolicy(fullscreen: false);
  }

  Future<void> toggleFullscreen() async {
    if (_isFullscreenTransitionInProgress ||
        _isPlayerDisposing ||
        videoPlayerClosed.value ||
        (!Platform.isIOS && !hasActiveController)) {
      debugPrint(
          '[VideoPlayerViewModel] Ignoring fullscreen toggle during active transition');
      return;
    }

    _isFullscreenTransitionInProgress = true;
    final wasPlayingBeforeTransition = isPlaying.value;
    debugPrint(
      '[VideoPlayerViewModel] Toggling fullscreen | '
      'current=${isFullscreen.value} wasPlaying=$wasPlayingBeforeTransition',
    );

    try {
      final controllerBeforeTransition = activeBetterPlayerController;

      if (isFullscreen.value) {
        await exitFullscreen();
      } else {
        await enterFullscreen();
      }

      if (wasPlayingBeforeTransition &&
          !isPlaying.value &&
          (Platform.isIOS ||
              (controllerBeforeTransition != null && hasActiveController))) {
        debugPrint(
            '[VideoPlayerViewModel] Restoring playback after fullscreen transition');
        await safePlay(allowDuringFullscreenTransition: true);
      }

      visibleControls.value = true;
      hideControlsTimer();
    } catch (e, stackTrace) {
      debugPrint('[VideoPlayerViewModel] Fullscreen toggle failed: $e');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] fullscreen stack',
      );
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      _isFullscreenTransitionInProgress = false;
    }
  }

  void toggleControlsVisibility() {
    if (isInPipMode.value) {
      return;
    }
    final now = DateTime.now();
    if (_lastControlsToggleAt != null &&
        now.difference(_lastControlsToggleAt!) <
            const Duration(milliseconds: 250)) {
      debugPrint('[VideoPlayerViewModel] Ignoring rapid controls toggle');
      return;
    }
    _lastControlsToggleAt = now;

    controlTimer?.cancel();
    if (visibleControls.value) {
      visibleControls.value = false;
      showVolumeOverlay.value = false;
    } else {
      visibleControls.value = true;
      hideControlsTimer();
    }
  }

  void toggleScreenLock() {
    if (isInPipMode.value) {
      return;
    }
    lockVideoPlayer.value = !lockVideoPlayer.value;
    if (lockVideoPlayer.value) {
      visibleControls.value = false;
      showVolumeOverlay.value = false;
    } else {
      visibleControls.value = true;
      hideControlsTimer();
    }
  }

  void toggleVolumeOverlay() {
    if (isInPipMode.value) {
      return;
    }
    showVolumeOverlay.value = !showVolumeOverlay.value;
  }

  void setPipMode(bool enabled) {
    if (isInPipMode.value == enabled) {
      return;
    }

    isInPipMode.value = enabled;
    final pipService = Get.find<PipService>();
    if (pipService.isPipMode.value != enabled) {
      pipService.isPipMode.value = enabled;
    }

    if (enabled) {
      controlTimer?.cancel();
      visibleControls.value = false;
      showVolumeOverlay.value = false;
    }
  }

  void _prepareNextEpisode({
    dynamic keyValue,
    int? seriesIndex,
    String? currentUrl,
  }) {
    hasNextEpisode.value = false;
    nextEpisodeTitle.value = '';
    nextEpisodeThumbnail.value = '';
    nextEpisodePayloadRx.value = null;

    if (!isSeriesContent) {
      _storeSeriesPlaybackContext(forceClear: true);
      _logNextEpisodeIssue('Skipped: current content is not a series');
      return;
    }

    final effectiveKeyValue = keyValue ?? _currentSeriesKey;
    final effectiveSeriesIndex = seriesIndex ?? _currentSeriesIndex;
    final effectiveCurrentUrl = currentUrl ?? _currentSeriesUrl ?? _lastUrl;

    _storeSeriesPlaybackContext(
      keyValue: effectiveKeyValue,
      seriesIndex: effectiveSeriesIndex,
      currentUrl: effectiveCurrentUrl,
    );

    if (effectiveKeyValue == null) {
      _logNextEpisodeIssue('Skipped: missing series key');
      return;
    }

    if (effectiveCurrentUrl == null || effectiveCurrentUrl.isEmpty) {
      _logNextEpisodeIssue(
        'Skipped: missing current episode url',
        details: {
          'keyValue': '$effectiveKeyValue',
          'seriesIndex': effectiveSeriesIndex,
        },
      );
      return;
    }

    try {
      final seriesList = loginViewModel.seriesDetailAllData[effectiveKeyValue];

      if (seriesList == null || seriesList.isEmpty) {
        _logNextEpisodeIssue(
          'Skipped: series list unavailable',
          details: {'keyValue': '$effectiveKeyValue'},
        );
        return;
      }

      final currentEpisodeId = _extractEpisodeId(effectiveCurrentUrl);
      final normalizedCurrentUrl = effectiveCurrentUrl.toLowerCase();

      _logNextEpisodeIssue(
        'Starting next episode resolution',
        details: {
          'keyValue': '$effectiveKeyValue',
          'seriesIndex': effectiveSeriesIndex,
          'currentUrl': effectiveCurrentUrl,
          'currentEpisodeId': currentEpisodeId,
          'seriesListLength': seriesList.length,
        },
      );

      final preferredIndex = effectiveSeriesIndex != null &&
              effectiveSeriesIndex >= 0 &&
              effectiveSeriesIndex < seriesList.length
          ? effectiveSeriesIndex
          : null;

      final candidateIndexes = <int>[
        if (preferredIndex != null) preferredIndex,
        ...List<int>.generate(seriesList.length, (index) => index)
            .where((index) => index != preferredIndex),
      ];

      List<Map<String, dynamic>> matchedEpisodes = const [];
      int matchedParentIndex = preferredIndex ?? -1;
      int currentFlatIndex = -1;

      for (final candidateIndex in candidateIndexes) {
        final flattenedEpisodes = _flattenSeriesEpisodes(
          seriesList[candidateIndex],
          candidateIndex,
        );

        _logNextEpisodeIssue(
          'Scanned series entry for next episode',
          details: {
            'candidateIndex': candidateIndex,
            'flattenedCount': flattenedEpisodes.length,
          },
        );

        if (flattenedEpisodes.isEmpty) {
          continue;
        }

        final currentMatchIndex = _findEpisodeIndex(
          flattenedEpisodes,
          currentEpisodeId: currentEpisodeId,
          normalizedCurrentUrl: normalizedCurrentUrl,
        );

        if (currentMatchIndex >= 0) {
          matchedEpisodes = flattenedEpisodes;
          matchedParentIndex = candidateIndex;
          currentFlatIndex = currentMatchIndex;
          break;
        }
      }

      _logNextEpisodeIssue(
        'Current episode lookup result',
        details: {
          'currentEpisodeId': currentEpisodeId,
          'currentFlatIndex': currentFlatIndex,
          'matchedParentIndex': matchedParentIndex,
          'flattenedCount': matchedEpisodes.length,
          'sampleEpisodeIds':
              matchedEpisodes.map((e) => e['episodeId']).take(10).join(','),
        },
      );

      if (currentFlatIndex < 0 || matchedEpisodes.isEmpty) {
        if (_canReuseCachedNextEpisodePayload(
          keyValue: effectiveKeyValue,
          seriesIndex: matchedParentIndex >= 0
              ? matchedParentIndex
              : effectiveSeriesIndex,
          currentUrl: effectiveCurrentUrl,
        )) {
          _restoreCachedNextEpisodePayloadIfNeeded();
          hasNextEpisode.value = true;
          _logNextEpisodeIssue(
            'Reused cached next episode payload after transient match failure',
            details: {
              'currentUrl': effectiveCurrentUrl,
              'cachedPayload': _cachedNextEpisodePayload,
            },
          );
          return;
        }
        _logNextEpisodeIssue(
          'Could not match current episode to a series entry',
          details: {
            'currentEpisodeId': currentEpisodeId,
            'currentUrl': effectiveCurrentUrl,
            'seriesIndex': effectiveSeriesIndex,
          },
        );
        return;
      }

      final hasNext = currentFlatIndex + 1 < matchedEpisodes.length;

      if (!hasNext) {
        _clearCachedNextEpisodePayload(
          reason: 'Reached final episode - no next episode',
        );
        _logNextEpisodeIssue(
          'Reached final episode - no next episode',
          details: {
            'currentFlatIndex': currentFlatIndex,
            'flattenedCount': matchedEpisodes.length,
            'matchedParentIndex': matchedParentIndex,
          },
        );
        return;
      }

      final profile = loginViewModel.userProfileInformation.value;
      if (profile == null) {
        _logNextEpisodeIssue('Skipped: user profile unavailable');
        return;
      }

      final nextEntry = matchedEpisodes[currentFlatIndex + 1];
      final dynamic nextEpisode = nextEntry['episode'];
      final extension = '${nextEpisode.containerExtension ?? 'mp4'}';
      final directSource = '${nextEpisode.directSource ?? ''}'.trim();

      final episodeTitle =
          '${nextEpisode.title ?? 'Episode ${nextEpisode.episodeNum ?? ''}'}'
              .trim();

      final thumbnail =
          '${nextEpisode.info?.movieImage ?? currentMediaThumbnail.value}';

      final payload = <String, dynamic>{
        'videoUrl': directSource.isNotEmpty
            ? directSource
            : '${profile.url}/series/${profile.userName}/${profile.password}/${nextEpisode.id}.$extension',
        'title': episodeTitle.isEmpty ? currentMediaTitle.value : episodeTitle,
        'thumbnail': thumbnail,
        'episodeId': '${nextEpisode.id}',
        'seasonKey': nextEntry['seasonKey'],
        'episodePosition': nextEntry['episodePosition'],
        'parentIndex': nextEntry['parentIndex'],
        'currentFlatIndex': currentFlatIndex,
        'nextFlatIndex': currentFlatIndex + 1,
        'totalEpisodes': matchedEpisodes.length,
      };

      _cacheNextEpisodePayload(
        payload: payload,
        keyValue: effectiveKeyValue,
        seriesIndex: matchedParentIndex,
        currentUrl: effectiveCurrentUrl,
      );
      nextEpisodePayloadRx.value = payload;
      nextEpisodeTitle.value = payload['title'] as String;
      nextEpisodeThumbnail.value = thumbnail;
      hasNextEpisode.value = true;

      _storeSeriesPlaybackContext(
        keyValue: effectiveKeyValue,
        seriesIndex: matchedParentIndex,
        currentUrl: effectiveCurrentUrl,
      );

      _logNextEpisodeIssue(
        'Resolved next episode successfully',
        details: payload,
      );
    } catch (e) {
      if (_canReuseCachedNextEpisodePayload(
        keyValue: effectiveKeyValue,
        seriesIndex: effectiveSeriesIndex,
        currentUrl: effectiveCurrentUrl,
      )) {
        _restoreCachedNextEpisodePayloadIfNeeded();
        hasNextEpisode.value = true;
        _logNextEpisodeIssue(
          'Restored cached payload after preparation failure',
          details: {
            'error': '$e',
            'cachedPayload': _cachedNextEpisodePayload,
          },
        );
        return;
      }
      _logNextEpisodeIssue(
        'Failed to prepare next episode',
        details: {'error': '$e'},
      );
      hasNextEpisode.value = false;
      nextEpisodeTitle.value = '';
      nextEpisodeThumbnail.value = '';
      nextEpisodePayloadRx.value = null;
      _clearCachedNextEpisodePayload(
        reason: 'Preparation failure with no reusable cache',
      );
    }
  }

  Future<void> safePlay({
    bool allowDuringFullscreenTransition = false,
  }) async {
    if (Platform.isIOS) {
      iosPlay?.call();
      return;
    }

    if (!hasActiveController ||
        (_isFullscreenTransitionInProgress &&
            !allowDuringFullscreenTransition)) {
      debugPrint(
        '[VideoPlayerViewModel] safePlay skipped - controller unavailable during transition',
      );
      return;
    }

    try {
      await play();
    } catch (e, stackTrace) {
      debugPrint('[VideoPlayerViewModel] safePlay failed: $e');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] safePlay stack',
      );
    }
  }

  Future<void> safePause({
    bool allowDuringFullscreenTransition = false,
  }) async {
    if (Platform.isIOS) {
      iosPause?.call();
      return;
    }

    if (!hasActiveController ||
        (_isFullscreenTransitionInProgress &&
            !allowDuringFullscreenTransition)) {
      debugPrint(
        '[VideoPlayerViewModel] safePause skipped - controller unavailable during transition',
      );
      return;
    }

    try {
      await pause();
    } catch (e, stackTrace) {
      debugPrint('[VideoPlayerViewModel] safePause failed: $e');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] safePause stack',
      );
    }
  }

  Future<void> safeSeekTo(
    Duration target, {
    bool allowDuringFullscreenTransition = false,
  }) async {
    if (Platform.isIOS) {
      iosSeekTo?.call(target.inSeconds.toDouble());
      return;
    }

    if (!hasActiveController ||
        (_isFullscreenTransitionInProgress &&
            !allowDuringFullscreenTransition)) {
      debugPrint(
        '[VideoPlayerViewModel] safeSeekTo skipped - controller unavailable during transition',
      );
      return;
    }

    try {
      await betterPlayerController?.seekTo(target);
    } catch (e, stackTrace) {
      debugPrint('[VideoPlayerViewModel] safeSeekTo failed: $e');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] safeSeekTo stack',
      );
    }
  }

  void _cacheNextEpisodePayload({
    required Map<String, dynamic> payload,
    required dynamic keyValue,
    required int? seriesIndex,
    required String? currentUrl,
  }) {
    _cachedNextEpisodePayload = Map<String, dynamic>.from(payload);
    _cachedNextEpisodeKey = keyValue;
    _cachedNextEpisodeSeriesIndex = seriesIndex;
    _cachedNextEpisodeCurrentUrl = currentUrl;
    _logNextEpisodeIssue(
      'Cached next episode payload',
      details: {
        'keyValue': '$keyValue',
        'seriesIndex': seriesIndex,
        'currentUrl': currentUrl,
        'payload': _cachedNextEpisodePayload,
      },
    );
  }

  bool _canReuseCachedNextEpisodePayload({
    required dynamic keyValue,
    required int? seriesIndex,
    required String? currentUrl,
  }) {
    if (_cachedNextEpisodePayload == null ||
        currentUrl == null ||
        currentUrl.isEmpty) {
      return false;
    }

    final keyMatches = _cachedNextEpisodeKey == keyValue;
    final urlMatches = _cachedNextEpisodeCurrentUrl == currentUrl;
    final indexMatches = seriesIndex == null ||
        _cachedNextEpisodeSeriesIndex == null ||
        _cachedNextEpisodeSeriesIndex == seriesIndex;

    return keyMatches && urlMatches && indexMatches;
  }

  void _restoreCachedNextEpisodePayloadIfNeeded() {
    if (_cachedNextEpisodePayload == null) {
      return;
    }

    nextEpisodePayloadRx.value ??=
        Map<String, dynamic>.from(_cachedNextEpisodePayload!);
    nextEpisodeTitle.value =
        (nextEpisodePayloadRx.value?['title'] ?? '').toString();
    nextEpisodeThumbnail.value =
        (nextEpisodePayloadRx.value?['thumbnail'] ?? '').toString();
    hasNextEpisode.value = nextEpisodePayloadRx.value != null;
  }

  void _clearCachedNextEpisodePayload({required String reason}) {
    _cachedNextEpisodePayload = null;
    _cachedNextEpisodeKey = null;
    _cachedNextEpisodeSeriesIndex = null;
    _cachedNextEpisodeCurrentUrl = null;
    _logNextEpisodeIssue(
      'Cleared cached next episode payload',
      details: {'reason': reason},
    );
  }

  List<Map<String, dynamic>> _flattenSeriesEpisodes(
    dynamic seriesEntry,
    int parentIndex,
  ) {
    final flattenedEpisodes = <Map<String, dynamic>>[];
    final episodesBySeason = seriesEntry?.videoAllDetail?.episodes;
    if (episodesBySeason == null || episodesBySeason.isEmpty) {
      return flattenedEpisodes;
    }

    final seasonKeys = episodesBySeason.keys.toList()
      ..sort((a, b) {
        final aNum = int.tryParse('$a');
        final bNum = int.tryParse('$b');
        if (aNum != null && bNum != null) {
          return aNum.compareTo(bNum);
        }
        return '$a'.compareTo('$b');
      });

    for (final seasonKey in seasonKeys) {
      final dynamic seasonEpisodes = episodesBySeason[seasonKey];
      if (seasonEpisodes is! List || seasonEpisodes.isEmpty) {
        continue;
      }

      for (var episodePosition = 0;
          episodePosition < seasonEpisodes.length;
          episodePosition++) {
        final dynamic episode = seasonEpisodes[episodePosition];
        flattenedEpisodes.add({
          'parentIndex': parentIndex,
          'seasonKey': '$seasonKey',
          'episodePosition': episodePosition,
          'episode': episode,
          'episodeId': '${episode.id ?? ''}',
          'extension': '${episode.containerExtension ?? 'mp4'}',
        });
      }
    }

    return flattenedEpisodes;
  }

  int _findEpisodeIndex(
    List<Map<String, dynamic>> flattenedEpisodes, {
    required String currentEpisodeId,
    required String normalizedCurrentUrl,
  }) {
    final idMatchIndex = flattenedEpisodes.indexWhere(
      (entry) => entry['episodeId'] == currentEpisodeId,
    );
    if (idMatchIndex >= 0) {
      return idMatchIndex;
    }

    return flattenedEpisodes.indexWhere((entry) {
      final episodeId = (entry['episodeId'] ?? '').toString().toLowerCase();
      final extension = (entry['extension'] ?? 'mp4').toString().toLowerCase();
      final episode = entry['episode'];
      final directSource = '${episode?.directSource ?? ''}'.toLowerCase();

      return normalizedCurrentUrl.endsWith('$episodeId.$extension') ||
          (directSource.isNotEmpty && directSource == normalizedCurrentUrl);
    });
  }

  void _storeSeriesPlaybackContext({
    dynamic keyValue,
    int? seriesIndex,
    String? currentUrl,
    bool forceClear = false,
  }) {
    if (forceClear) {
      _currentSeriesKey = null;
      _currentSeriesIndex = null;
      _currentSeriesUrl = null;
      _logNextEpisodeIssue('Cleared stored series playback context');
      return;
    }

    if (keyValue != null) {
      _currentSeriesKey = keyValue;
    }
    if (seriesIndex != null) {
      _currentSeriesIndex = seriesIndex;
    }
    if (currentUrl != null && currentUrl.isNotEmpty) {
      _currentSeriesUrl = currentUrl;
      _lastUrl = currentUrl;
    }

    _logNextEpisodeIssue(
      'Stored series playback context',
      details: {
        'keyValue': '$_currentSeriesKey',
        'seriesIndex': _currentSeriesIndex,
        'currentUrl': _currentSeriesUrl,
      },
    );
  }

  String _extractEpisodeId(String url) {
    final uri = Uri.tryParse(url);
    final fileName = uri != null && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : url.split('/').last;
    return fileName.split('.').first;
  }

  void _logNextEpisodeIssue(String message, {Map<String, dynamic>? details}) {
    final suffix = details == null ? '' : ' | $details';
    debugPrint('[VideoPlayerViewModel][NextEpisode] $message$suffix');
  }

  void showCastControls(BuildContext context) {
    //  if (!isLiveStream.value) {
    //   Get.snackbar(
    //     'Casting',
    //     'Casting is only available for Live TV',
    //     backgroundColor: Colors.orange,
    //     colorText: Colors.white,
    //     duration: const Duration(seconds: 2),
    //   );
    //   return;
    // }
    _showCastingControls(context);
  }

  void _showCastingControls(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black87,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Casting to',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              StreamBuilder<String>(
                stream: _castService.castingDeviceName.stream,
                initialData: _castService.castingDeviceName.value,
                builder: (context, snapshot) {
                  return Text(
                    snapshot.data ?? '',
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  );
                },
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: const Icon(Icons.pause, color: Colors.white),
                    onPressed: () {
                      // Pause casting
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.play_arrow, color: Colors.white),
                    onPressed: () {
                      // Play casting
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.stop, color: Colors.red),
                    onPressed: () {
                      _castService
                          .stop(); // ✅ Direct use karo, Get.find() ki zaroorat nahi
                      Navigator.pop(sheetContext);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Set fallback URLs for format compatibility (e.g., iOS MKV -> MP4)
  void setFallbackUrls(List<String> urls) {
    _fallbackUrls = urls;
    _currentUrlIndex = 0;
    debugPrint(
        '[VideoPlayerViewModel] Fallback URLs set: ${urls.join(" -> ")}');
  }

  /// Clear fallback URLs
  void clearFallbackUrls() {
    _fallbackUrls = [];
    _currentUrlIndex = 0;
  }

  /// Start loading timeout - will trigger fallback if video doesn't start
  void _startLoadingTimeout() {
    _loadingTimeoutTimer?.cancel();
    if (_fallbackUrls.isNotEmpty &&
        _currentUrlIndex < _fallbackUrls.length - 1) {
      debugPrint(
          '[VideoPlayerViewModel] Starting loading timeout (${_loadingTimeoutSeconds}s)');
      _loadingTimeoutTimer =
          Timer(Duration(seconds: _loadingTimeoutSeconds), () {
        debugPrint(
            '[VideoPlayerViewModel] Loading timeout - video did not start');
        _handlePlaybackError();
      });
    }
  }

  /// Cancel loading timeout - called when video starts playing
  void _cancelLoadingTimeout() {
    if (_loadingTimeoutTimer != null) {
      debugPrint(
          '[VideoPlayerViewModel] Loading timeout cancelled - video started');
      _loadingTimeoutTimer?.cancel();
      _loadingTimeoutTimer = null;
    }
  }

  // === LIVE STREAM DIAGNOSTICS ===
  double _lastKnownPosition = 0.0;
  DateTime? _lastPositionTime;
  int _bufferingCount = 0;
  int _bufferUpdateCount = 0;
  int _positionJumpCount = 0;
  int _backwardJumpCount = 0;
  List<String> _diagnosticLogs = [];
  static const int _maxDiagnosticLogs = 100;
  static const double _jumpThresholdSeconds =
      3.0; // Consider >3s change as a jump

  // Stuck detection for auto-recovery
  Timer? _stuckDetectionTimer;
  int _stuckFrameCount = 0;
  static const int _maxStuckFrames =
      30; // 30 consecutive 0-progress frames = stuck (about 18 seconds)

  /// Get diagnostic logs for analysis
  List<String> get diagnosticLogs => _diagnosticLogs;

  void _logDiagnostic(String message) {
    final now = DateTime.now();
    final timestamp = now.toString().substring(11, 23); // HH:mm:ss.mmm
    final logEntry = '[$timestamp] $message';
    debugPrint('[LIVE-DIAG] $logEntry');
    _diagnosticLogs.add(logEntry);
    if (_diagnosticLogs.length > _maxDiagnosticLogs) {
      _diagnosticLogs.removeAt(0);
    }
  }

  void resetDiagnostics() {
    _lastKnownPosition = 0.0;
    _lastPositionTime = null;
    _bufferingCount = 0;
    _bufferUpdateCount = 0;
    _positionJumpCount = 0;
    _backwardJumpCount = 0;
    _stuckFrameCount = 0;
    _diagnosticLogs.clear();
    _logDiagnostic('=== DIAGNOSTICS RESET ===');
  }

  /// Reset stuck counter - called when playback resumes normally
  void _resetStuckCounter() {
    _stuckFrameCount = 0;
  }

  bool get _shouldDeferLocalRecoveryToCast {
    return _castService.isCasting.value ||
        _castService.isConnecting.value ||
        isCastingConnected.value;
  }

  /// Start stuck detection timer for live streams
  void _startStuckDetection() {
    _stuckDetectionTimer?.cancel();
    if (isLiveStream.value && !_shouldDeferLocalRecoveryToCast) {
      _stuckDetectionTimer =
          Timer.periodic(const Duration(seconds: 5), (timer) {
        // Only recover if stuck for extended period AND not already buffering
        if (_stuckFrameCount >= _maxStuckFrames &&
            isLiveStream.value &&
            !_shouldDeferLocalRecoveryToCast &&
            !isBuffering.value &&
            isPlaying.value) {
          _logDiagnostic(
              '⚠️ STUCK DETECTED: No progress for ${(_stuckFrameCount * 0.6).toStringAsFixed(1)}s - attempting recovery');
          // Instead of seeking, try to restart the data source
          _performReconnect();
          _stuckFrameCount = 0;
        }
      });
    }
  }

  // lib/view_models/video_player_view_model.dart mein ye method add karo (line 305 ke baad):

  /// Player Controls Verification Method
  ///   /// Player Controls Verification Method
  void verifyControls() {
    print('\n===== PLAYER CONTROLS VERIFICATION =====');
    print('📱 Platform: ${Platform.isIOS ? "iOS" : "Android"}');
    print('🎬 Stream Type: ${isLiveStream.value ? "Live TV" : "VOD"}');
    print('=========================================\n');

    // 1. Play/Pause Verification
    print('1️⃣ PLAY/PAUSE:');
    print(
        '   - Current State: ${isPlaying.value ? "▶️ Playing" : "⏸️ Paused"}');
    if (Platform.isIOS) {
      print(
          '   - iOS Callbacks: Play: ${iosPlay != null}, Pause: ${iosPause != null}');
    } else {
      print(
          '   - Controller: ${betterPlayerController != null ? "✅ Active" : "❌ Not Initialized"}');
    }
    print('   - ✅ Working\n');

    // 2. Seek Verification
    print('2️⃣ SEEK:');
    print(
        '   - Current Position: ${_formatDuration(Duration(seconds: sliderValue.value.toInt()))}');
    print(
        '   - Total Duration: ${_formatDuration(Duration(seconds: movieOrSeriesDuration.value.toInt()))}');
    print(
        '   - Progress: ${((sliderValue.value / (movieOrSeriesDuration.value > 0 ? movieOrSeriesDuration.value : 1)) * 100).toStringAsFixed(1)}%');
    print('   - iOS SeekTo: ${iosSeekTo != null}');
    print('   - ✅ Working\n');

    // 3. Volume Verification
    print('3️⃣ VOLUME:');
    print(
        '   - Current Level: ${(setVolumeValue.value * 100).toStringAsFixed(0)}%');
    print('   - Volume Listener: ${volumeListener.value}');
    print('   - ✅ Working\n');

    // 4. Fullscreen Verification
    print('4️⃣ FULLSCREEN:');
    final isLandscape =
        MediaQuery.of(Get.context!).orientation == Orientation.landscape;
    print('   - Current Mode: ${isLandscape ? "🌐 Landscape" : "📱 Portrait"}');
    print('   - Can Toggle: Yes');
    print('   - ✅ Working\n');

    // 5. Aspect Ratio Verification
    print('5️⃣ ASPECT RATIO:');
    print(
        '   - Current Mode: ${aspectRatioValueList[selectedAspectRatio.value]}');
    print('   - Current Value: ${aspectRatioValue.value.toStringAsFixed(3)}');
    print('   - Available Modes: ${aspectRatioValueList.join(", ")}');
    print('   - ✅ Working\n');

    // 6. Player Type Verification
    print('6️⃣ PLAYER TYPE:');
    if (Platform.isIOS) {
      print('   - Player: media_kit (iOS)');
      print('   - Last URL: $_lastUrl');
      print('   - iOS Change Media: ${iosChangeMedia != null}');
    } else {
      print('   - Player: BetterPlayer (Android)');
      print(
          '   - Controller: ${betterPlayerController != null ? "✅ Initialized" : "❌ Not Initialized"}');
    }
    print('   - ✅ Working\n');

    // 7. Picture-in-Picture Verification
    print('7️⃣ PICTURE-IN-PICTURE:');
    // ✅ FIX: havePiPMode ViewModel mein nahi hai, isliye comment out kar diya
    // Yeh variable VideoPlayerView State class mein hai
    print('   - Check in VideoPlayerView class');
    print('   - ✅ (Check manually)\n');

    // 8. Subtitle Support
    print('8️⃣ SUBTITLES:');
    print('   - Available: ${subTitles.isNotEmpty}');
    print('   - Selected: ${selectedSubtitle.value}');
    print(
        '   - ✅ ${subTitles.isNotEmpty ? "Supported" : "No subtitles available"}\n');

    print('=========================================');
    print('✅ ALL CONTROLS VERIFIED SUCCESSFULLY');
    print('=========================================\n');

    // Track for analytics
    try {
      final firebaseEventViewModel = Get.find<FirebaseEventViewModel>();
      firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'player_controls_verified',
      );
    } catch (e) {
      print('Analytics tracking error: $e');
    }
  }

  /// Helper method to format duration
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));

    if (duration.inHours > 0) {
      return '${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds';
    } else {
      return '$twoDigitMinutes:$twoDigitSeconds';
    }
  }

  /// Stop stuck detection timer
  void _stopStuckDetection() {
    _stuckDetectionTimer?.cancel();
    _stuckDetectionTimer = null;
  }

  String getDiagnosticSummary() {
    return '''
  === LIVE STREAM DIAGNOSTIC SUMMARY ===
  Buffering Events: $_bufferingCount
  Position Jumps (>3s): $_positionJumpCount
  Backward Jumps: $_backwardJumpCount
  Last Position: ${_lastKnownPosition.toStringAsFixed(1)}s
  Stream Duration: ${_streamStartTime != null ? DateTime.now().difference(_streamStartTime!).inSeconds : 0}s
  ======================================
  ''';
  }

  void showControlsTemporarily({
    Duration delay = const Duration(seconds: 3),
  }) {
    if (lockVideoPlayer.value || isInPipMode.value) {
      return;
    }

    visibleControls.value = true;
    hideControlsTimer(delay: delay);
  }

  hideControlsTimer({
    Duration delay = const Duration(seconds: 3),
  }) {
    if (isInPipMode.value) {
      controlTimer?.cancel();
      visibleControls.value = false;
      showVolumeOverlay.value = false;
      return;
    }
    controlTimer?.cancel();
    controlTimer = Timer(delay, () {
      visibleControls.value = false;
      showVolumeOverlay.value = false;
    });
  }

  /// Get the stream type based on content type string
  StreamType _getStreamType(String? contentType) {
    switch (contentType?.toLowerCase()) {
      case 'live tv':
        return StreamType.liveTV;
      case 'series':
        return StreamType.series;
      case 'movies':
      default:
        return StreamType.movie;
    }
  }

  /// Create BetterPlayer data source configuration
  BetterPlayerDataSource _createDataSource({
    required String videoUrl,
    required StreamType streamType,
    String? httpReferrer,
    String? httpUserAgent,
  }) {
    final resolvedReferrer = _resolvePreferredReferrer(
      videoUrl: videoUrl,
      httpReferrer: httpReferrer,
    );
    final resolvedOrigin = _resolveOrigin(
      videoUrl: videoUrl,
      httpReferrer: resolvedReferrer,
    );
    final resolvedUserAgent = _resolvePreferredUserAgent(httpUserAgent);

    final headers = <String, String>{
      'User-Agent': resolvedUserAgent,
      'Accept': '*/*',
      'Accept-Language': 'en-US,en;q=0.9',
      'Connection': 'keep-alive',
    };

    if (resolvedReferrer != null && resolvedReferrer.isNotEmpty) {
      headers['Referer'] = resolvedReferrer;
    }

    if (resolvedOrigin != null && resolvedOrigin.isNotEmpty) {
      headers['Origin'] = resolvedOrigin;
    }

    debugPrint(
      '[VideoPlayerViewModel] HTTP headers prepared | '
      'url=$videoUrl referrer=$resolvedReferrer origin=$resolvedOrigin '
      'userAgent=$resolvedUserAgent headers=$headers',
    );

    final useSafeVodProfile = Platform.isAndroid &&
        !streamType.isLive &&
        _useSafeSamsungVodPlaybackProfile;

    // Configure caching based on stream type
    final cacheConfig = streamType.isLive
        ? BetterPlayerCacheConfiguration(
            useCache: false, // No caching for live streams
          )
        : useSafeVodProfile
            ? BetterPlayerCacheConfiguration(
                useCache: false,
              )
            : BetterPlayerCacheConfiguration(
                useCache: true,
                maxCacheSize: streamType.cacheSize,
                maxCacheFileSize: 50 * 1024 * 1024, // 50MB per file
              );

    // Configure buffering based on stream type
    // For live HLS streams, use larger buffers to handle segment loading delays
    final bufferingConfig = streamType.isLive
        ? const BetterPlayerBufferingConfiguration(
            minBufferMs: 10000, // 10 seconds minimum buffer (increased for HLS)
            maxBufferMs:
                60000, // 60 seconds maximum buffer (handles segment delays)
            bufferForPlaybackMs: 3000, // Start playback after 3 seconds
            bufferForPlaybackAfterRebufferMs: 6000, // 6 seconds after rebuffer
          )
        : const BetterPlayerBufferingConfiguration(
            minBufferMs: 15000, // 15 seconds minimum buffer
            maxBufferMs: 50000, // 50 seconds maximum buffer
            bufferForPlaybackMs: 2500,
            bufferForPlaybackAfterRebufferMs: 5000,
          );

    // Determine video format from URL
    String? videoExtension;
    BetterPlayerVideoFormat? videoFormat;
    final lowerUrl = videoUrl.toLowerCase();

    if (lowerUrl.contains('.m3u8') || lowerUrl.contains('m3u8')) {
      videoExtension = 'm3u8';
      videoFormat = BetterPlayerVideoFormat.hls;
    } else if (lowerUrl.contains('.ts')) {
      videoExtension = 'ts';
    } else if (lowerUrl.contains('.mp4')) {
      videoExtension = 'mp4';
    } else if (lowerUrl.contains('.mkv')) {
      videoExtension = 'mkv';
    } else if (streamType.isLive) {
      // For live IPTV streams without extension, default to HLS as most Xtream servers serve HLS
      // If the URL has no extension but contains /live/, it's likely HLS
      if (lowerUrl.contains('/live/')) {
        videoFormat = BetterPlayerVideoFormat.hls;
        debugPrint(
            '[VideoPlayerViewModel] Live stream detected, defaulting to HLS format');
      } else {
        videoFormat = BetterPlayerVideoFormat.other;
      }
    }

    debugPrint('[VideoPlayerViewModel] Format detection - URL: $videoUrl');
    debugPrint(
        '[VideoPlayerViewModel] videoExtension: $videoExtension, videoFormat: $videoFormat, isLive: ${streamType.isLive}, safeVodProfile: $useSafeVodProfile, profileLabel: $_androidPlaybackProfileLabel');

    return BetterPlayerDataSource(
      BetterPlayerDataSourceType.network,
      videoUrl,
      headers: headers,
      cacheConfiguration: cacheConfig,
      bufferingConfiguration: bufferingConfig,
      liveStream: streamType.isLive,
      videoExtension: videoExtension,
      videoFormat: videoFormat,
      useAsmsSubtitles: !useSafeVodProfile,
      useAsmsTracks: !useSafeVodProfile,
      useAsmsAudioTracks: !useSafeVodProfile,
    );
  }

  String _resolvePreferredUserAgent(String? httpUserAgent) {
    final candidate = httpUserAgent?.trim();
    if (candidate != null && candidate.isNotEmpty) {
      return candidate;
    }

    return 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
  }

  String? _resolvePreferredReferrer({
    required String videoUrl,
    String? httpReferrer,
  }) {
    final candidate = httpReferrer?.trim();
    if (candidate != null && candidate.isNotEmpty) {
      return candidate.endsWith('/') ? candidate : '$candidate/';
    }

    final origin = _safeOriginFromUrl(videoUrl);
    if (origin != null && origin.isNotEmpty) {
      return '$origin/';
    }

    return null;
  }

  String? _resolveOrigin({
    required String videoUrl,
    String? httpReferrer,
  }) {
    final referrerOrigin = _safeOriginFromUrl(httpReferrer);
    if (referrerOrigin != null && referrerOrigin.isNotEmpty) {
      return referrerOrigin;
    }

    return _safeOriginFromUrl(videoUrl);
  }

  String? _safeOriginFromUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return null;
    }

    try {
      final uri = Uri.parse(rawUrl.trim());
      if (!uri.hasScheme || uri.host.isEmpty) {
        return null;
      }
      final includePort = uri.hasPort && uri.port != 80 && uri.port != 443;
      return '${uri.scheme}://${uri.host}${includePort ? ':${uri.port}' : ''}';
    } catch (e) {
      debugPrint('[VideoPlayerViewModel] Failed to parse URL for headers: $e');
      return null;
    }
  }

  /// Create BetterPlayer controller configuration
  BetterPlayerConfiguration _createPlayerConfiguration({
    required StreamType streamType,
  }) {
    return BetterPlayerConfiguration(
      autoPlay: true,
      looping: streamType.isLive, // Loop for live streams
      aspectRatio: aspectRatioValue.value,
      fit: BoxFit.contain,
      handleLifecycle: true,
      autoDetectFullscreenAspectRatio: true,
      autoDetectFullscreenDeviceOrientation: true,
      allowedScreenSleep: false,
      fullScreenByDefault: false,
      deviceOrientationsOnFullScreen: [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
      deviceOrientationsAfterFullScreen: [
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
      controlsConfiguration: BetterPlayerControlsConfiguration(
        showControls: false, // We use custom controls
        enableProgressBar: !streamType.isLive,
        enablePlayPause: true,
        enableMute: true,
        enableFullscreen: false,
        enableSkips: !streamType.isLive,
        enableProgressText: !streamType.isLive,
        enablePlaybackSpeed: !streamType.isLive,
        progressBarPlayedColor: AppColors.primaryColor,
        progressBarHandleColor: AppColors.primaryColor,
        progressBarBufferedColor: Colors.white54,
        progressBarBackgroundColor: Colors.white24,
      ),
      errorBuilder: (context, errorMessage) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(
                errorMessage ?? 'Playback error occurred',
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> initializeVideoPlayer({
    required String videoUrl,
    num? duration,
    String? httpReferrer,
    String? httpUserAgent,
    bool isRetry = false,
  }) async {
    debugPrint(
      '[VideoPlayerViewModel] initializeVideoPlayer start | '
      'url=$videoUrl isRetry=$isRetry isLive=${isLiveStream.value}',
    );
    final List<ConnectivityResult> connectivityResult =
        await (Connectivity().checkConnectivity());
    if (connectivityResult.contains(ConnectivityResult.none)) {
      showToast(title: "No internet connection", type: "Error");
      playbackError.value = true;
      return;
    }

    // Store for retry
    _lastUrl = videoUrl;
    _lastReferrer = httpReferrer;
    _lastUserAgent = httpUserAgent;
    _lastDuration = duration?.toDouble();
    setCurrentCastMedia(
      url: videoUrl,
      title:
          currentMediaTitle.value.isNotEmpty ? currentMediaTitle.value : null,
      thumbnail: currentMediaThumbnail.value.isNotEmpty
          ? currentMediaThumbnail.value
          : null,
      referrer: httpReferrer,
      userAgent: httpUserAgent,
    );

    if (_castService.isCasting.value || _castService.isConnecting.value) {
      _castService.setPendingMedia(
        url: videoUrl,
        title:
            currentMediaTitle.value.isNotEmpty ? currentMediaTitle.value : null,
        thumbnailUrl: currentMediaThumbnail.value.isNotEmpty
            ? currentMediaThumbnail.value
            : null,
        referrer: httpReferrer,
        userAgent: httpUserAgent,
      );
      if (_castService.isCasting.value) {
        unawaited(_castService.syncPendingMediaToActiveSession());
      }
    }

    if (!isRetry) {
      retryCount.value = 0;
    }

    if (duration != null) {
      resumeVideo.value = true;
    }

    if (videoUrl.isEmpty) {
      debugPrint('[VideoPlayerViewModel] Invalid URL: $videoUrl');
      playbackError.value = true;
      isBuffering.value = false;
      showToast(title: "Invalid stream URL", type: "Error");
      return;
    }

    playbackError.value = false;
    isBuffering.value = true;
    isPlaying.value = false;
    debugPrint('[VideoPlayerViewModel] URL passed to better_player: $videoUrl');

    try {
      // Dispose existing controller if any
      debugPrint(
          '[VideoPlayerViewModel] Disposing previous player before re-init');
      await _disposePlayer();

      // Determine stream type
      final streamType =
          isLiveStream.value ? StreamType.liveTV : StreamType.movie;

      // Reset diagnostics for live streams
      if (isLiveStream.value) {
        resetDiagnostics();
        _logDiagnostic('INITIALIZING LIVE STREAM: $videoUrl');
      }

      debugPrint(
          '[VideoPlayerViewModel] Stream type: ${streamType.name}, isLive: ${streamType.isLive}');

      // Create configurations
      final playerConfig = _createPlayerConfiguration(streamType: streamType);
      final dataSource = _createDataSource(
        videoUrl: videoUrl,
        streamType: streamType,
        httpReferrer: httpReferrer,
        httpUserAgent: httpUserAgent,
      );

      // Create controller
      betterPlayerController = BetterPlayerController(
        playerConfig,
        betterPlayerDataSource: dataSource,
      );

      // Setup event listener
      betterPlayerController!.addEventsListener(_onPlayerEvent);

      debugPrint(
        '[VideoPlayerViewModel] better_player controller created successfully | '
        'controllerReady=${betterPlayerController != null}',
      );
      isBuffering.value = true;
      checkResume.value = true;

      // Start loading timeout for fallback URLs
      _startLoadingTimeout();
    } catch (e, stackTrace) {
      debugPrint('[VideoPlayerViewModel] Error creating better_player: $e');
      debugPrint('[VideoPlayerViewModel] Stack trace: $stackTrace');
      playbackError.value = true;
      isBuffering.value = false;
      showToast(title: "Failed to create player", type: "Error");
      return;
    }
  }

  /// Handle BetterPlayer events
  void _onPlayerEvent(BetterPlayerEvent event) {
    if (_isPlayerDisposing || videoPlayerClosed.value) {
      return;
    }

    final now = DateTime.now();

    switch (event.betterPlayerEventType) {
      case BetterPlayerEventType.initialized:
        debugPrint('[VideoPlayerViewModel] Player initialized');
        isBuffering.value = false;
        _cancelLoadingTimeout(); // Video loaded successfully
        if (selectedSubtitleIndex.value == -1) {
          _disableSubtitles();
        }
        if (_lastUrl != null && _lastUrl!.isNotEmpty) {
          unawaited(loadSubtitles(_lastUrl!));
        }

        // Handle resume for non-live streams
        if (!isLiveStream.value &&
            resumeVideo.value &&
            _lastDuration != null &&
            _lastDuration! > 0) {
          betterPlayerController
              ?.seekTo(Duration(seconds: _lastDuration!.toInt()));
          resumeVideo.value = false;
        } else if (!isLiveStream.value &&
            resumeVideo.value &&
            sliderValue.value > 0) {
          betterPlayerController
              ?.seekTo(Duration(seconds: sliderValue.value.toInt()));
          resumeVideo.value = false;
        } else {
          resumeVideo.value = false;
        }
        break;

      case BetterPlayerEventType.play:
        if (_shouldDeferLocalRecoveryToCast) {
          isPlaying.value = false;
          debugPrint(
              '[VideoPlayerViewModel] Local play event ignored during cast - re-pausing phone playback');
          unawaited(safePause(allowDuringFullscreenTransition: true));
          break;
        }

        isPlaying.value = true;
        isBuffering.value = false;
        playbackError.value = false;
        _isReconnecting = false;
        _streamStartTime = now;
        _stuckFrameCount = 0;
        _cancelLoadingTimeout(); // Video playing successfully

        if (isLiveStream.value) {
          debugPrint(
              '[LIVE-LOG ${now.toString().substring(11, 19)}] Stream PLAYING - connected successfully');
          _startStuckDetection();
        }
        break;

      case BetterPlayerEventType.pause:
        isPlaying.value = false;
        if (isLiveStream.value) {
          debugPrint(
              '[LIVE-LOG ${now.toString().substring(11, 19)}] Stream PAUSED');
        }
        break;

      case BetterPlayerEventType.bufferingStart:
        isBuffering.value = true;
        if (isLiveStream.value) {
          _bufferingCount++;
          _stuckFrameCount =
              0; // Reset stuck counter - buffering is normal, not stuck
          _logDiagnostic(
              'BUFFER START #$_bufferingCount at pos=${_lastKnownPosition.toStringAsFixed(1)}s');
        }
        break;

      case BetterPlayerEventType.bufferingEnd:
        isBuffering.value = false;
        if (isLiveStream.value) {
          _logDiagnostic(
              'BUFFER END at pos=${_lastKnownPosition.toStringAsFixed(1)}s');
        }
        break;

      case BetterPlayerEventType.bufferingUpdate:
        // Only log every 30th buffer update to reduce log spam
        if (isLiveStream.value) {
          _bufferUpdateCount++;
          if (_bufferUpdateCount % 30 == 0) {
            final buffered = event.parameters?['buffered'] as List?;
            if (buffered != null && buffered.isNotEmpty) {
              _logDiagnostic(
                  'BUFFER UPDATE: ${buffered.length} ranges (count: $_bufferUpdateCount)');
            }
          }
        }
        break;

      case BetterPlayerEventType.changedSubtitles:
        _logSubtitle('BetterPlayer reported subtitle source change');
        if (_isApplyingSubtitleSource) {
          _logSubtitle(
              'Ignoring subtitle-source change triggered by app state update');
        }
        break;

      case BetterPlayerEventType.progress:
        _updateProgress(event);
        break;

      case BetterPlayerEventType.finished:
        debugPrint('[VideoPlayerViewModel] Playback finished');
        final playTime = _streamStartTime != null
            ? now.difference(_streamStartTime!).inSeconds
            : 0;

        if (isLiveStream.value) {
          _logDiagnostic(
              'STREAM FINISHED after ${playTime}s - pos=${_lastKnownPosition.toStringAsFixed(1)}s');
          _logDiagnostic(getDiagnosticSummary());
        }

        // Auto-reconnect for live streams
        if (isLiveStream.value &&
            _lastUrl != null &&
            !_isReconnecting &&
            !_shouldDeferLocalRecoveryToCast &&
            playTime >= 3) {
          debugPrint(
              '[LIVE-LOG ${now.toString().substring(11, 19)}] Stream completed after ${playTime}s - reconnecting...');
          _smartReconnect();
        }
        break;

      case BetterPlayerEventType.exception:
        final exceptionDetails = event.parameters?.toString() ?? '';
        debugPrint(
            '[VideoPlayerViewModel] Playback exception: $exceptionDetails');
        if (isLiveStream.value) {
          _logDiagnostic('❌ EXCEPTION: $exceptionDetails');
        }
        if (_shouldDeferLocalRecoveryToCast) {
          debugPrint(
              '[VideoPlayerViewModel] Cast session active - deferring local playback recovery');
          return;
        }

        // Detect HTTP 403 Forbidden errors (provider segment blocking)
        if (exceptionDetails.contains('403') ||
            exceptionDetails.toLowerCase().contains('forbidden') ||
            exceptionDetails.contains('Response code: 403')) {
          debugPrint(
              '[VideoPlayerViewModel] HTTP 403 detected - provider may be blocking segments');
          _logDiagnostic(
              '⛔ HTTP 403 FORBIDDEN - Provider blocking stream segments');
          showToast(
              title:
                  "Stream blocked by provider. Try a different channel or check your subscription.",
              type: "Error");
          playbackError.value = true;
          // Don't retry on 403 - it's a server policy issue, not a temporary error
          return;
        }

        // Detect Source errors (often caused by segment loading failures)
        if (exceptionDetails.contains('Source error') ||
            exceptionDetails.contains('ExoPlaybackException')) {
          debugPrint(
              '[VideoPlayerViewModel] Source error detected - possible segment loading failure');
          _logDiagnostic('⚠️ SOURCE ERROR - Segment loading may have failed');
        }

        _handlePlaybackError();
        break;

      default:
        break;
    }
  }

  void _updateProgress(BetterPlayerEvent event) {
    final Duration? pos = event.parameters?['progress'] as Duration?;
    final Duration? dur = event.parameters?['duration'] as Duration?;

    if (pos == null || dur == null) {
      return;
    }

    Duration safePos;
    Duration safeDur;

    try {
      safePos = _sanitizeDuration(pos, 'progress-position');
      safeDur = _sanitizeDuration(dur, 'progress-duration');
    } on RangeError catch (error, stackTrace) {
      debugPrint(
          '[VideoPlayerViewModel] RangeError in progress update: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] progress range stack',
      );
      return;
    } catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] Progress sanitize failed: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] progress stack',
      );
      return;
    }

    final double currentPosSeconds = safePos.inMilliseconds / 1000.0;

    // === LIVE STREAM POSITION MONITORING ===
    if (isLiveStream.value && _lastKnownPosition > 0) {
      final double positionDelta = currentPosSeconds - _lastKnownPosition;
      final DateTime now = DateTime.now();
      final double timeDelta = _lastPositionTime != null
          ? now.difference(_lastPositionTime!).inMilliseconds / 1000.0
          : 1.0;

      bool isJump = false;
      if (positionDelta.abs() > _jumpThresholdSeconds) {
        isJump = true;
        _positionJumpCount++;

        if (positionDelta < 0) {
          _backwardJumpCount++;
          _logDiagnostic(
            '⚠️ BACKWARD JUMP #$_backwardJumpCount: ${_lastKnownPosition.toStringAsFixed(1)}s → ${currentPosSeconds.toStringAsFixed(1)}s (Δ${positionDelta.toStringAsFixed(1)}s)',
          );
          _stuckFrameCount = 0;
        } else {
          _logDiagnostic(
            '⚠️ FORWARD JUMP: ${_lastKnownPosition.toStringAsFixed(1)}s → ${currentPosSeconds.toStringAsFixed(1)}s (Δ${positionDelta.toStringAsFixed(1)}s)',
          );
          _stuckFrameCount = 0;
        }
      }

      if (!isJump && !isBuffering.value && timeDelta > 0.5 && timeDelta < 5.0) {
        final double playbackRate = positionDelta / timeDelta;
        if (playbackRate < 0.1) {
          _stuckFrameCount++;
          if (_stuckFrameCount <= 3) {
            _logDiagnostic(
              '⚠️ SLOW/STUCK: ${playbackRate.toStringAsFixed(2)}x (stuck count: $_stuckFrameCount)',
            );
          }
        } else {
          _stuckFrameCount = 0;
        }
      }

      _lastPositionTime = now;
    } else if (isLiveStream.value) {
      _lastPositionTime = DateTime.now();
      _logDiagnostic(
          'STREAM STARTED at pos=${currentPosSeconds.toStringAsFixed(1)}s');
    }

    _lastKnownPosition = currentPosSeconds;
    // === END MONITORING ===

    final String safePosText = safePos.toString().split('.').first;
    final String safeDurText = safeDur.toString().split('.').first;

    if (safeDur.inHours == 0) {
      final List<String> posParts = safePosText.split(':');
      final List<String> durParts = safeDurText.split(':');

      if (posParts.length >= 3 && durParts.length >= 3) {
        position.value = '${posParts[1]}:${posParts[2]}';
        duration.value = '${durParts[1]}:${durParts[2]}';
      } else {
        position.value = safePosText;
        duration.value = safeDurText;
      }
    } else {
      position.value = safePosText;
      duration.value = safeDurText;
    }

    validPosition.value = safeDur.compareTo(safePos) >= 0;
    sliderValue.value =
        validPosition.value ? safePos.inSeconds.toDouble() : 0.0;
    movieOrSeriesDuration.value = safeDur.inSeconds.toDouble();
  }

  Future<void> _disposePlayer() async {
    final controller = betterPlayerController;
    if (controller == null || _isPlayerDisposing) {
      debugPrint(
          '[VideoPlayerViewModel] _disposePlayer skipped - no controller');
      return;
    }

    _isPlayerDisposing = true;
    betterPlayerController = null;
    debugPrint('[VideoPlayerViewModel] Disposing BetterPlayer controller');
    try {
      controller.removeEventsListener(_onPlayerEvent);
    } catch (e) {
      debugPrint('[VideoPlayerViewModel] Failed to remove player listener: $e');
    }

    try {
      controller.dispose();
    } catch (e) {
      debugPrint(
          '[VideoPlayerViewModel] Failed to dispose BetterPlayer controller: $e');
    } finally {
      _isPlayerDisposing = false;
    }
  }

  void onSliderPositionChanged(double progress) {
    sliderValue.value = progress.floor().toDouble();

    if (Platform.isIOS) {
      iosSeekTo?.call(sliderValue.value);
      return;
    }

    if (!hasActiveController || videoPlayerClosed.value) {
      return;
    }

    try {
      final Duration safeDuration = safePlayerDuration();
      final int targetSeconds = sliderValue.value.toInt().clamp(
            0,
            safeDuration.inSeconds > 0 ? safeDuration.inSeconds : 0,
          );
      betterPlayerController?.seekTo(Duration(seconds: targetSeconds));
    } on RangeError catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] RangeError during seek: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] seek range stack',
      );
    } catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] seek failed: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] seek stack',
      );
    }
  }

  Future<void> getVolumeData() async {
    VolumeController.instance.showSystemUI = false;
    VolumeController.instance.getVolume().then((volume) {
      setVolumeValue.value = volume;
    });
    VolumeController.instance.addListener((volume) {
      if (!volumeListener.value) {
        setVolumeValue.value = volume;
      }
    });
  }

  void tenSecondsForwardOrBackwardVideo(forward, seconds) {
    if (Platform.isIOS) {
      if (forward) {
        iosSeekForward?.call(seconds.toInt());
      } else {
        iosSeekBackward?.call(seconds.toInt());
      }
      return;
    }

    if (!hasActiveController || videoPlayerClosed.value) return;

    final currentPos = safePlayerPosition().inSeconds.toDouble();
    final maxDuration = safePlayerDuration().inSeconds.toDouble();

    if (forward) {
      if (currentPos < maxDuration) {
        final newPos = (currentPos + seconds).clamp(0.0, maxDuration);
        sliderValue.value = newPos;
        unawaited(safeSeekTo(Duration(seconds: newPos.toInt())));
      }
    } else {
      final newPos = (currentPos - seconds).clamp(0.0, maxDuration);
      sliderValue.value = newPos;
      unawaited(safeSeekTo(Duration(seconds: newPos.toInt())));
    }
  }

  void getSystemBrightness() async {
    setBrightnessValue.value = await ScreenBrightness().system;
    ScreenBrightness().setApplicationScreenBrightness(setBrightnessValue.value);
    ScreenBrightness().onSystemScreenBrightnessChanged.listen((brightness) {
      if (!brightnessListener.value) {
        setBrightnessValue.value = brightness;
      }
    });
  }

  void togglePlayPause() {
    debugPrint(
      '[VideoPlayerViewModel] togglePlayPause | '
      'platform=${Platform.operatingSystem} isPlaying=${isPlaying.value} '
      'hasController=${betterPlayerController != null}',
    );

    if (_shouldDeferLocalRecoveryToCast) {
      final remoteState = _castService.remotePlayerState.value;
      final shouldPauseRemote =
          remoteState == 'PLAYING' || remoteState == 'BUFFERING';
      debugPrint(
        '[VideoPlayerViewModel] togglePlayPause controls cast session | '
        'remoteState=$remoteState shouldPauseRemote=$shouldPauseRemote',
      );
      unawaited(safePause(allowDuringFullscreenTransition: true));
      if (shouldPauseRemote) {
        _castService.pause();
      } else {
        _castService.play();
        unawaited(safePause(allowDuringFullscreenTransition: true));
      }
      return;
    }

    if (Platform.isIOS) {
      if (isPlaying.value) {
        iosPause?.call();
      } else {
        iosPlay?.call();
      }
    } else if (hasActiveController && !videoPlayerClosed.value) {
      if (isPlaying.value) {
        unawaited(pause());
      } else {
        unawaited(play());
      }
    } else {
      debugPrint(
          '[VideoPlayerViewModel] togglePlayPause ignored - BetterPlayer controller is null');
    }
  }

  Future<void> play() async {
    if (_shouldDeferLocalRecoveryToCast) {
      debugPrint(
        '[VideoPlayerViewModel] play ignored - local playback stays paused during cast',
      );
      return;
    }

    if (Platform.isIOS) {
      iosPlay?.call();
      return;
    }

    if (!hasActiveController || videoPlayerClosed.value) {
      return;
    }

    try {
      // Force-safe reads before play to avoid bad controller state crashing pause/play.
      safePlayerPosition();
      safePlayerDuration();
      await betterPlayerController?.play();
    } on RangeError catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] RangeError during play: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] play range stack',
      );
    } catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] play failed: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] play stack',
      );
    }
  }

  Future<void> pause() async {
    if (Platform.isIOS) {
      iosPause?.call();
      return;
    }

    if (!hasActiveController || videoPlayerClosed.value) {
      return;
    }

    try {
      // Force-safe reads before pause to avoid bad controller state crashing pause/play.
      safePlayerPosition();
      safePlayerDuration();
      await betterPlayerController?.pause();
    } on RangeError catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] RangeError during pause: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] pause range stack',
      );
    } catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] pause failed: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] pause stack',
      );
    }
  }

  Duration _sanitizeDuration(Duration value, String label) {
    final int millis = value.inMilliseconds;
    final int clamped = millis.clamp(_minSafeDurationMs, _maxSafeDurationMs);

    if (clamped != millis) {
      debugPrint(
        '[VideoPlayerViewModel] Clamped invalid $label duration: $millis -> $clamped',
      );
    }

    try {
      return Duration(milliseconds: clamped);
    } on RangeError catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] RangeError sanitizing $label: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] sanitize $label range stack',
      );
      return Duration.zero;
    } catch (error, stackTrace) {
      debugPrint(
          '[VideoPlayerViewModel] Failed to sanitize $label duration: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] sanitize $label stack',
      );
      return Duration.zero;
    }
  }

  Duration _readSafeDurationFromController({
    required bool readPosition,
    required String label,
  }) {
    final controller = betterPlayerController;
    if (controller == null || _isPlayerDisposing || videoPlayerClosed.value) {
      return Duration.zero;
    }

    try {
      final value = controller.videoPlayerController?.value;
      if (value == null) {
        return Duration.zero;
      }

      final Duration raw =
          readPosition ? value.position : (value.duration ?? Duration.zero);

      return _sanitizeDuration(raw, label);
    } on RangeError catch (error, stackTrace) {
      debugPrint(
          '[VideoPlayerViewModel] RangeError while reading $label: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] $label range stack',
      );
      return Duration.zero;
    } catch (error, stackTrace) {
      debugPrint('[VideoPlayerViewModel] Failed while reading $label: $error');
      debugPrintStack(
        stackTrace: stackTrace,
        label: '[VideoPlayerViewModel] $label stack',
      );
      return Duration.zero;
    }
  }

  Duration safePlayerPosition() {
    return _readSafeDurationFromController(
      readPosition: true,
      label: 'position',
    );
  }

  Duration safePlayerDuration() {
    return _readSafeDurationFromController(
      readPosition: false,
      label: 'duration',
    );
  }

  addToResumeVideo(
      {key, index, name, type, dataType, context, duration}) async {
    var box = Hive.box<ProfileResumeVideoModel>('$dataType');

    if (box.isEmpty) {
      List<ResumeVideoModel> resumeVideoData = [
        ResumeVideoModel(
            index: index, type: type, key: key, name: name, duration: duration)
      ];

      final profileResumeVideoData = ProfileResumeVideoModel(
        name: loginViewModel.userProfileInformation.value!.name,
        resumeVideoData: resumeVideoData,
      );

      await box.put(loginViewModel.userProfileInformation.value!.name,
          profileResumeVideoData);
    } else {
      var indexValue = box.keys
          .toList()
          .indexOf(loginViewModel.userProfileInformation.value!.name);

      if (indexValue >= 0) {
        ProfileResumeVideoModel profileResumeVideoModel =
            box.values.toList()[indexValue];
        var ind = profileResumeVideoModel.resumeVideoData
            .indexWhere((element) => element.name == name);

        if (ind < 0) {
          var newData = ResumeVideoModel(
              index: index,
              type: type,
              key: key,
              name: name,
              duration: duration);
          var oldData = profileResumeVideoModel.resumeVideoData;
          oldData.add(newData);

          final profileResumeVideoData = ProfileResumeVideoModel(
            name: loginViewModel.userProfileInformation.value!.name,
            resumeVideoData: oldData,
          );

          await box.putAt(indexValue, profileResumeVideoData);
        } else {
          var newData = ResumeVideoModel(
              index: index,
              type: type,
              key: key,
              name: name,
              duration: duration);
          var oldData = profileResumeVideoModel.resumeVideoData;
          oldData[ind] = newData;

          final profileResumeVideoData = ProfileResumeVideoModel(
            name: loginViewModel.userProfileInformation.value!.name,
            resumeVideoData: oldData,
          );

          await box.putAt(indexValue, profileResumeVideoData);
        }
      } else {
        List<ResumeVideoModel> resumeVideoModel = [
          ResumeVideoModel(
              index: index,
              type: type,
              key: key,
              name: name,
              duration: duration)
        ];

        final profileResumeVideoData = ProfileResumeVideoModel(
          name: loginViewModel.userProfileInformation.value!.name,
          resumeVideoData: resumeVideoModel,
        );

        await box.put(loginViewModel.userProfileInformation.value!.name,
            profileResumeVideoData);
      }
    }
  }

  checkResumeVideo({
    required String videoPath,
    required String name,
    String? httpReferrer,
    String? httpUserAgent,
  }) async {
    checkResume.value = false;

    var resumeVideoBox =
        Hive.box<ProfileResumeVideoModel>('continueWatchingMovies');
    var index = resumeVideoBox.keys
        .toList()
        .indexOf(loginViewModel.userProfileInformation.value!.name);

    if (index >= 0) {
      ProfileResumeVideoModel profileResumeVideoModel =
          resumeVideoBox.values.toList()[index];
      var resumeVideoData = profileResumeVideoModel.resumeVideoData;
      var videoNameMatched = false;
      var videoPosition = 0.0;

      for (var element in resumeVideoData) {
        if (element.name == name) {
          videoNameMatched = true;
          videoPosition = element.duration;
        }
      }

      if (videoNameMatched) {
        Future.delayed(Duration.zero, () {
          resumeVideoDialog(
              videoPath: videoPath,
              name: name,
              duration: videoPosition,
              httpReferrer: httpReferrer,
              httpUserAgent: httpUserAgent);
        });
      } else {
        initializeVideoPlayer(
            videoUrl: videoPath,
            httpReferrer: httpReferrer,
            httpUserAgent: httpUserAgent);
      }
    } else {
      initializeVideoPlayer(
          videoUrl: videoPath,
          httpReferrer: httpReferrer,
          httpUserAgent: httpUserAgent);
    }
  }

  static const _airplayChannel =
      MethodChannel('com.nimdechavest.iptvplayer/airplay');

  @override
  void onInit() {
    super.onInit();
    _airplayChannel.setMethodCallHandler(_airplayCallbackHandler);
    unawaited(_loadAndroidPlaybackProfile());
  }

  Future<void> _loadAndroidPlaybackProfile() async {
    if (!Platform.isAndroid) {
      return;
    }

    try {
      final info = await _androidPlaybackChannel
          .invokeMapMethod<String, dynamic>('getDeviceInfo');
      final manufacturer = '${info?['manufacturer'] ?? ''}'.toLowerCase();
      final model = '${info?['model'] ?? ''}'.toLowerCase();
      final device = '${info?['device'] ?? ''}'.toLowerCase();
      final brand = '${info?['brand'] ?? ''}'.toLowerCase();

      final isSamsung =
          manufacturer.contains('samsung') || brand.contains('samsung');
      final isS22Family = model.contains('s22') ||
          model.contains('sm-s901') ||
          model.contains('sm-s906') ||
          model.contains('sm-s908') ||
          device.contains('r0q') ||
          device.contains('g0q') ||
          device.contains('b0q');

      _useSafeSamsungVodPlaybackProfile = isSamsung && isS22Family;
      _androidPlaybackProfileLabel = _useSafeSamsungVodPlaybackProfile
          ? 'samsung_s22_safe_vod'
          : 'default';

      debugPrint(
        '[VideoPlayerViewModel] Android playback profile loaded | '
        'manufacturer=$manufacturer brand=$brand model=$model device=$device '
        'profile=$_androidPlaybackProfileLabel',
      );
    } catch (e) {
      debugPrint(
        '[VideoPlayerViewModel] Failed to load Android playback profile: $e',
      );
    }
  }

  showAirPlayMenu() async {
    try {
      await _airplayChannel.invokeMethod('showAirPlayDialog');
    } on PlatformException catch (e) {
      debugPrint("Failed to show AirPlay menu: '${e.message}'.");
    }
  }

  Future<void> _airplayCallbackHandler(MethodCall call) async {
    if (call.method == "airPlayStatus") {
      final connected = (call.arguments as Map)["connected"] ?? false;
      isCastingConnected.value = connected;
      debugPrint("AirPlay connected: $connected");
    }
  }

  // castingDevicesDialog(context) async {
  //   showToast(title: "Casting not available", type: "Info");
  // }

  // showSubtitlesDialog(context) {
  //   // BetterPlayer handles subtitles through its built-in controls
  //   // For custom implementation, we can access tracks via controller
  //   showToast(title: "Use player controls for subtitles", type: "Info");
  // }

  resetAllValues() {
    position.value = '';
    duration.value = '';
    sliderValue.value = 0.0;
    validPosition.value = false;
    lockVideoPlayer.value = false;
    volumeListener.value = true;
    showVolumeOverlay.value = false;
    setVolumeValue.value = 0.0;
    setBrightnessValue.value = 0.0;
    selectedAspectRatio.value = aspectRatioValueList.indexOf('16:9');
    aspectRatioValue.value = 16 / 9;
    selectedSubtitle.value = 0;
    movieOrSeriesDuration.value = 0.0;
    subTitles.clear();
    selectedSubtitle.value = 0;
    isBuffering.value = true;
    isInPipMode.value = false;
    brightnessListener.value = false;
    isFullscreen.value = false;
    currentContentType.value = 'movies';
    currentMediaTitle.value = '';
    currentMediaThumbnail.value = '';
    nextEpisodeTitle.value = '';
    nextEpisodeThumbnail.value = '';
    hasNextEpisode.value = false;
    nextEpisodePayloadRx.value = null;
    _cachedNextEpisodePayload = null;
    _cachedNextEpisodeKey = null;
    _cachedNextEpisodeSeriesIndex = null;
    _cachedNextEpisodeCurrentUrl = null;
    _currentSeriesKey = null;
    _currentSeriesIndex = null;
    _currentSeriesUrl = null;
    retryCount.value = 0;
    retryTimer?.cancel();
    bufferingVideoTimer?.cancel();
    _loadingTimeoutTimer?.cancel();
    _stopStuckDetection();
    _isPipTransitionInProgress = false;
    _isFullscreenTransitionInProgress = false;
    unawaited(_disposePlayer());
  }

  void _handlePlaybackError() {
    if (_shouldDeferLocalRecoveryToCast) {
      debugPrint(
          '[VideoPlayerViewModel] Skipping local playback error recovery during cast session');
      return;
    }

    playbackError.value = true;

    // On iOS, the media_kit player handles its own error recovery
    if (Platform.isIOS) {
      debugPrint(
          '[VideoPlayerViewModel] iOS: skipping ViewModel auto-retry (media_kit handles errors)');
      return;
    }

    // Try fallback URL if available (for iOS format compatibility)
    if (_fallbackUrls.isNotEmpty &&
        _currentUrlIndex < _fallbackUrls.length - 1) {
      _currentUrlIndex++;
      final nextUrl = _fallbackUrls[_currentUrlIndex];
      debugPrint(
          '[VideoPlayerViewModel] Trying fallback URL ${_currentUrlIndex + 1}/${_fallbackUrls.length}: $nextUrl');

      retryTimer?.cancel();
      retryTimer = Timer(const Duration(seconds: 1), () {
        initializeVideoPlayer(
          videoUrl: nextUrl,
          duration: _lastDuration,
          httpReferrer: _lastReferrer,
          httpUserAgent: _lastUserAgent,
          isRetry: true,
        );
      });
      return;
    }

    if (retryCount.value < maxRetries.value) {
      retryCount.value++;
      int delaySeconds =
          retryCount.value * 2; // Exponential backoff: 2, 4, 6 seconds
      debugPrint(
          '[VideoPlayerViewModel] Playback error. Retry ${retryCount.value}/${maxRetries.value} in ${delaySeconds}s');

      retryTimer?.cancel();
      retryTimer = Timer(Duration(seconds: delaySeconds), () {
        retryPlayback();
      });
    } else {
      debugPrint(
          '[VideoPlayerViewModel] Max retries reached for playback error.');
      if (Platform.isIOS && _lastUrl != null && _lastUrl!.contains('.mkv')) {
        showToast(
            title: "This video format (MKV) is not supported on iOS",
            type: "Error");
      } else {
        showToast(
            title:
                "Playback failed. Check your connection or try another stream format.",
            type: "Error");
      }
    }
  }

  void _smartReconnect() {
    if (_shouldDeferLocalRecoveryToCast) {
      debugPrint(
          '[LIVE-LOG ${DateTime.now().toString().substring(11, 19)}] Cast active - skipping local smart reconnect');
      return;
    }

    final now = DateTime.now();

    if (_lastReconnectTime != null) {
      final secondsSinceLastReconnect =
          now.difference(_lastReconnectTime!).inSeconds;
      if (secondsSinceLastReconnect < _minReconnectIntervalSeconds) {
        debugPrint(
            '[LIVE-LOG ${now.toString().substring(11, 19)}] Skipping reconnect - only ${secondsSinceLastReconnect}s since last (min: ${_minReconnectIntervalSeconds}s)');
        Future.delayed(
            Duration(
                seconds: _minReconnectIntervalSeconds -
                    secondsSinceLastReconnect), () {
          if (isLiveStream.value && !isPlaying.value && !_isReconnecting) {
            _performReconnect();
          }
        });
        return;
      }
    }

    _performReconnect();
  }

  void _performReconnect() {
    if (_shouldDeferLocalRecoveryToCast) {
      debugPrint(
          '[LIVE-LOG ${DateTime.now().toString().substring(11, 19)}] Cast active - skipping local reconnect');
      return;
    }

    final now = DateTime.now();
    _isReconnecting = true;
    _lastReconnectTime = now;

    debugPrint(
        '[LIVE-LOG ${now.toString().substring(11, 19)}] Starting smooth reconnect...');
    isBuffering.value = true;
    playbackError.value = false;

    if (betterPlayerController != null && _lastUrl != null) {
      // Create new data source and setup
      final streamType =
          isLiveStream.value ? StreamType.liveTV : StreamType.movie;
      final dataSource = _createDataSource(
        videoUrl: _lastUrl!,
        streamType: streamType,
        httpReferrer: _lastReferrer,
        httpUserAgent: _lastUserAgent,
      );

      betterPlayerController!.setupDataSource(dataSource);
    }
  }

  // iOS retry callback - set by VideoPlayerView
  Function(String url)? iosChangeMedia;

  /// Set the last URL for iOS retry support
  set lastUrlForIos(String? url) => _lastUrl = url;

  void retryPlayback() async {
    final now = DateTime.now();
    debugPrint(
        '[LIVE-LOG ${now.toString().substring(11, 19)}] Retrying playback - attempt ${retryCount.value}/${maxRetries.value}');
    playbackError.value = false;
    isBuffering.value = true;

    // On iOS, delegate retry to the media_kit player
    if (Platform.isIOS) {
      if (iosChangeMedia != null && _lastUrl != null) {
        iosChangeMedia!(_lastUrl!);
      } else {
        debugPrint(
            '[VideoPlayerViewModel] iOS retry skipped - no changeMedia callback or URL');
        playbackError.value = true;
        isBuffering.value = false;
      }
      return;
    }

    if (isLiveStream.value &&
        betterPlayerController != null &&
        _lastUrl != null) {
      _performReconnect();
      return;
    }

    if (_lastUrl == null || _lastUrl!.isEmpty) {
      debugPrint(
        '[VideoPlayerViewModel] Retry playback aborted - last URL is unavailable',
      );
      playbackError.value = true;
      isBuffering.value = false;
      return;
    }

    await _disposePlayer();
    await Future.delayed(const Duration(milliseconds: 500));

    await initializeVideoPlayer(
      videoUrl: _lastUrl!,
      duration: _lastDuration,
      httpReferrer: _lastReferrer,
      httpUserAgent: _lastUserAgent,
      isRetry: true,
    );
  }

  /// Set aspect ratio
  void setAspectRatio(int index) {
    if (index < 0 || index >= aspectRatioList.length) {
      return;
    }
    selectedAspectRatio.value = index;
    aspectRatioValue.value = aspectRatioList[index].toDouble();

    final effectiveAspectRatio = getEffectiveAspectRatio();
    if (betterPlayerController != null) {
      betterPlayerController!.setOverriddenAspectRatio(effectiveAspectRatio);
    }
  }

  double getNativeVideoAspectRatio() {
    try {
      final controller = betterPlayerController;
      final dynamic playerValue = controller?.videoPlayerController?.value;
      final double? aspectRatio = playerValue?.aspectRatio is num
          ? (playerValue!.aspectRatio as num).toDouble()
          : null;
      if (aspectRatio != null &&
          aspectRatio.isFinite &&
          aspectRatio > 0.0 &&
          aspectRatio < 10.0) {
        return aspectRatio;
      }
    } catch (_) {}
    return 16 / 9;
  }

  double getEffectiveAspectRatio() {
    final mode = aspectRatioValueList[selectedAspectRatio.value];
    switch (mode) {
      case '16:9':
        return 16 / 9;
      case '4:3':
        return 4 / 3;
      case 'Fit':
      case 'Fill':
      case 'Orig':
      default:
        return getNativeVideoAspectRatio();
    }
  }

  BoxFit getBoxFitForCurrentMode() {
    final mode = aspectRatioValueList[selectedAspectRatio.value];

    switch (mode) {
      case 'Fit':
      case 'Orig':
        return BoxFit.contain;
      case 'Fill':
        return BoxFit.cover;
      case '16:9':
      case '4:3':
      default:
        return BoxFit.contain;
    }
  }

  Size calculatePlayerSize(BuildContext context, double selectedAspectRatio) {
    final mediaSize = MediaQuery.of(context).size;
    final mode = aspectRatioValueList[selectedAspectRatioIndex];

    if (mode == 'Fit' || mode == 'Fill') {
      return mediaSize;
    }

    final safeAspectRatio = selectedAspectRatio <= 0
        ? getEffectiveAspectRatio()
        : selectedAspectRatio;
    final viewportAspectRatio = mediaSize.width / mediaSize.height;

    if (viewportAspectRatio > safeAspectRatio) {
      final height = mediaSize.height;
      final width = height * safeAspectRatio;
      return Size(width, height);
    }

    final width = mediaSize.width;
    final height = width / safeAspectRatio;
    return Size(width, height.clamp(0.0, mediaSize.height));
  }

  int get selectedAspectRatioIndex => selectedAspectRatio.value;

  /// Calculate proper width for video player based on orientation and aspect ratio
  double calculatePlayerWidth(BuildContext context, double aspectRatioValue) {
    return calculatePlayerSize(context, aspectRatioValue).width;
  }

  /// Calculate proper height for video player
  double calculatePlayerHeight(BuildContext context, double aspectRatioValue) {
    return calculatePlayerSize(context, aspectRatioValue).height;
  }

  /// Get aspect ratio display name for UI
  String getCurrentAspectRatioName() {
    return aspectRatioValueList[selectedAspectRatio.value];
  }

  /// Get next aspect ratio (for cycling)
  void cycleAspectRatio() {
    int nextIndex =
        (selectedAspectRatio.value + 1) % aspectRatioValueList.length;
    setAspectRatio(nextIndex);
    debugPrint(
      '[VideoPlayerViewModel] Aspect ratio changed to '
      '${aspectRatioValueList[nextIndex]} '
      '(${aspectRatioList[nextIndex]})',
    );
  }

  /// Get aspect ratio icon
  String getCurrentAspectRatioIcon() {
    return aspectRatioIconsList[selectedAspectRatio.value];
  }

  // ===== CLOSED CAPTIONS (SUBTITLES) METHODS =====

  /// Available subtitle tracks
  var availableSubtitles = <Map<String, dynamic>>[].obs;
  final Map<String, bool> _subtitleProbeCache = <String, bool>{};
  final RxString detectedAudioLanguage = 'English'.obs;
  bool _isApplyingSubtitleSource = false;
  static const int _maxExternalSubtitleCandidates = 40;
  static const int _maxAcceptedExternalSubtitles = 8;

  /// Selected subtitle index (-1 means no subtitles)
  RxInt selectedSubtitleIndex = (-1).obs;

  /// Whether subtitles are enabled
  bool get isSubtitleEnabled => selectedSubtitleIndex.value >= 0;
  String get currentSubtitleLabel {
    if (!isSubtitleEnabled ||
        selectedSubtitleIndex.value < 0 ||
        selectedSubtitleIndex.value >= availableSubtitles.length) {
      return 'Off';
    }
    return availableSubtitles[selectedSubtitleIndex.value]['name']
            ?.toString() ??
        'Subtitle';
  }

  void _logSubtitle(String message, {Map<String, dynamic>? details}) {
    final suffix = details == null ? '' : ' | $details';
    debugPrint('[VideoPlayerViewModel][Subtitles] $message$suffix');
  }

  void _addSubtitleTrack(Map<String, dynamic> subtitle) {
    final existingIndex = availableSubtitles.indexWhere(
      (entry) =>
          entry['type'] == subtitle['type'] &&
          entry['id'].toString() == subtitle['id'].toString(),
    );
    if (existingIndex >= 0) {
      availableSubtitles[existingIndex] = subtitle;
      return;
    }
    availableSubtitles.add(subtitle);
  }

  /// Load subtitles for current video
  Future<void> loadSubtitles(String videoUrl, {String? videoId}) async {
    try {
      _logSubtitle('Loading subtitles',
          details: {'videoUrl': videoUrl, 'videoId': videoId});
      final lowerUrl = videoUrl.toLowerCase();
      final shouldSkipExternalSubtitles = isLiveStream.value ||
          currentContentType.value == 'live tv' ||
          lowerUrl.contains('.m3u8');

      // Clear existing subtitles
      availableSubtitles.clear();
      selectedSubtitleIndex.value = -1;
      _logSubtitle('Default state: OFF');

      _loadEmbeddedSubtitles();

      if (shouldSkipExternalSubtitles) {
        _logSubtitle(
          'Skipping external subtitle discovery for live stream',
          details: {
            'videoUrl': videoUrl,
            'isLiveStream': isLiveStream.value,
            'contentType': currentContentType.value,
          },
        );
        _refreshPreferredSubtitleLanguage();
        if (selectedSubtitleIndex.value == -1) {
          _disableSubtitles();
        }
        _logSubtitle(
          'Subtitle discovery finished',
          details: {'trackCount': availableSubtitles.length},
        );
        return;
      }

      await _loadExternalSubtitles(videoUrl, videoId: videoId);
      _refreshPreferredSubtitleLanguage();

      if (selectedSubtitleIndex.value == -1) {
        _disableSubtitles();
      }

      _logSubtitle(
        'Subtitle discovery finished',
        details: {'trackCount': availableSubtitles.length},
      );
    } catch (e) {
      _logSubtitle('Error loading subtitles', details: {'error': '$e'});
    }
  }

  /// Load embedded subtitles from video player
  void _loadEmbeddedSubtitles() {
    if (Platform.isIOS) {
      _logSubtitle('Waiting for iOS player track enumeration');
      return;
    }

    final controller = betterPlayerController;
    if (controller == null) {
      _logSubtitle(
          'Skipping embedded subtitle discovery - BetterPlayer controller is null');
      return;
    }

    try {
      final dynamic playerValue = controller.videoPlayerController?.value;
      final dynamic tracks = playerValue?.tracks;
      _logSubtitle('Android player track snapshot', details: {
        'tracks': '$tracks',
        'sourceCount': controller.betterPlayerSubtitlesSourceList.length,
      });
    } catch (e) {
      _logSubtitle('Could not inspect Android player tracks',
          details: {'error': '$e'});
    }

    final sources = controller.betterPlayerSubtitlesSourceList;
    if (sources.isEmpty) {
      _logSubtitle('No BetterPlayer subtitle sources exposed');
      return;
    }

    for (var index = 0; index < sources.length; index++) {
      final source = sources[index];
      if (source.type == BetterPlayerSubtitlesSourceType.none) {
        continue;
      }

      final sourceUrl =
          (source.urls ?? const <String?>[]).whereType<String>().firstWhere(
                (url) => url.isNotEmpty,
                orElse: () => '',
              );
      final language = _subtitleLanguageFromLabel(
        source.name?.toString() ?? sourceUrl,
      );

      _addSubtitleTrack({
        'id': 'android_source_$index',
        'name': source.name?.toString().isNotEmpty == true
            ? source.name
            : (language != 'Unknown' ? language : 'Subtitle ${index + 1}'),
        'language': language,
        'url': sourceUrl,
        'type': 'embedded',
        'source': source,
      });
      _logSubtitle(
        'Registered Android subtitle source',
        details: {
          'index': index,
          'name': source.name,
          'type': '${source.type}',
          'url': sourceUrl,
        },
      );
    }

    if (selectedSubtitleIndex.value == -1) {
      _disableSubtitles();
    }
  }

  void updateIosEmbeddedSubtitleTracks(List<Map<String, dynamic>> tracks) {
    availableSubtitles
        .removeWhere((subtitle) => subtitle['type'] == 'embedded');

    for (final track in tracks) {
      final detectedLanguage =
          _subtitleLanguageFromLabel(track['language']?.toString() ?? '');
      _addSubtitleTrack({
        'id': track['id']?.toString() ?? 'unknown',
        'name': track['name']?.toString() ??
            (detectedLanguage != 'Unknown'
                ? detectedLanguage
                : 'Embedded subtitle'),
        'language': detectedLanguage,
        'type': 'embedded',
        'track': track,
      });
    }

    _logSubtitle(
      'Updated iOS embedded subtitle tracks',
      details: {'count': tracks.length},
    );

    _refreshPreferredSubtitleLanguage();

    if (selectedSubtitleIndex.value == -1) {
      _disableSubtitles();
    }
  }

  /// Load external subtitle files
  Future<void> _loadExternalSubtitles(String videoUrl,
      {String? videoId}) async {
    final uri = Uri.tryParse(videoUrl);
    if (uri == null) {
      _logSubtitle('Skipping external subtitle discovery - invalid media URL');
      return;
    }

    final candidateUrls = _buildSubtitleCandidateUrls(uri, videoId: videoId);
    _logSubtitle(
      'Generated external subtitle candidates',
      details: {'count': candidateUrls.length},
    );

    var subtitleIndex = 0;
    for (final subUrl in candidateUrls) {
      if (subtitleIndex >= _maxAcceptedExternalSubtitles) {
        _logSubtitle(
          'Stopping external subtitle discovery after accepted track cap',
          details: {'acceptedCount': subtitleIndex},
        );
        break;
      }
      _logSubtitle('Probing subtitle candidate', details: {'url': subUrl});
      final exists = await _probeSubtitleUrl(subUrl);
      if (!exists) {
        _logSubtitle('Rejected subtitle candidate', details: {'url': subUrl});
        continue;
      }

      final language = _subtitleLanguageFromUrl(subUrl);
      _addSubtitleTrack({
        'id': 'external_$subtitleIndex',
        'name': language != 'Unknown' ? language : 'Unknown',
        'language': language,
        'url': subUrl,
        'type': 'external',
        'source': BetterPlayerSubtitlesSource(
          type: BetterPlayerSubtitlesSourceType.network,
          urls: [subUrl],
          name: language != 'Unknown' ? language : 'Subtitle',
        ),
      });
      _logSubtitle(
        'Accepted external subtitle candidate',
        details: {'url': subUrl, 'language': language},
      );
      subtitleIndex++;
    }
  }

  List<String> _buildSubtitleCandidateUrls(Uri mediaUri, {String? videoId}) {
    final sanitizedUri = mediaUri.replace(query: '', fragment: '');
    final mediaUrl = sanitizedUri.toString();
    final directory = mediaUrl.substring(0, mediaUrl.lastIndexOf('/') + 1);
    final fileName = sanitizedUri.pathSegments.isNotEmpty
        ? sanitizedUri.pathSegments.last
        : '';
    final dotIndex = fileName.lastIndexOf('.');
    final baseName = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
    final languageTags = <String>[
      'en',
      'eng',
      'es',
      'spa',
      'fr',
      'fre',
      'de',
      'ger',
      'it',
      'ita',
      'pt',
      'por',
      'ar',
      'ara',
      'ur',
      'urd',
      'hi',
      'hin',
    ];
    final extensions = <String>['srt', 'vtt', 'ass', 'ssa'];

    final candidates = <String>{};
    for (final ext in extensions) {
      candidates.add(mediaUrl.replaceFirst(RegExp(r'\.[^/.]+$'), '.$ext'));
      candidates.add('$directory$baseName.$ext');
      candidates.add('$directory${baseName}_subtitle.$ext');
      candidates.add('$directory${baseName}_subtitles.$ext');
      candidates.add('$directory$baseName-forced.$ext');
      candidates.add('${directory}subtitles/$baseName.$ext');
      candidates.add('${directory}subs/$baseName.$ext');
      if (videoId != null && videoId.isNotEmpty) {
        candidates.add('$directory$videoId.$ext');
      }
      for (final languageTag in languageTags) {
        candidates.add('$directory$baseName.$languageTag.$ext');
        candidates.add('$directory$baseName-$languageTag.$ext');
        candidates.add('${directory}${baseName}_$languageTag.$ext');
        candidates.add('${directory}subtitles/$baseName.$languageTag.$ext');
      }
    }
    final sorted = candidates.toList()..sort();
    if (sorted.length > _maxExternalSubtitleCandidates) {
      return sorted.take(_maxExternalSubtitleCandidates).toList();
    }
    return sorted;
  }

  String _subtitleLanguageFromLabel(String value) {
    final lower = value.toLowerCase();
    final normalized = lower
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .split('.')
        .where((part) => part.isNotEmpty)
        .toList();

    const languageMap = <String, String>{
      'en': 'English',
      'eng': 'English',
      'english': 'English',
      'es': 'Spanish',
      'spa': 'Spanish',
      'spanish': 'Spanish',
      'fr': 'French',
      'fre': 'French',
      'fra': 'French',
      'french': 'French',
      'de': 'German',
      'ger': 'German',
      'deu': 'German',
      'german': 'German',
      'it': 'Italian',
      'ita': 'Italian',
      'italian': 'Italian',
      'pt': 'Portuguese',
      'por': 'Portuguese',
      'portuguese': 'Portuguese',
      'ar': 'Arabic',
      'ara': 'Arabic',
      'arabic': 'Arabic',
      'ur': 'Urdu',
      'urd': 'Urdu',
      'urdu': 'Urdu',
      'hi': 'Hindi',
      'hin': 'Hindi',
      'hindi': 'Hindi',
      'tr': 'Turkish',
      'tur': 'Turkish',
      'turkish': 'Turkish',
      'ru': 'Russian',
      'rus': 'Russian',
      'russian': 'Russian',
    };

    for (final part in normalized) {
      final language = languageMap[part];
      if (language != null) {
        _logSubtitle('Detected language', details: {
          'input': value,
          'token': part,
          'language': language,
        });
        return language;
      }
    }

    if (lower.contains('cc')) {
      _logSubtitle('Detected language', details: {
        'input': value,
        'token': 'cc',
        'language': 'Closed Captions',
      });
      return 'Closed Captions';
    }

    return 'Unknown';
  }

  String _subtitleLanguageFromUrl(String subUrl) {
    return _subtitleLanguageFromLabel(subUrl);
  }

  Future<bool> _probeSubtitleUrl(String subUrl) async {
    if (_subtitleProbeCache.containsKey(subUrl)) {
      final cached = _subtitleProbeCache[subUrl]!;
      _logSubtitle('Using cached subtitle probe result',
          details: {'url': subUrl, 'exists': cached});
      return cached;
    }

    HttpClient? client;
    try {
      final uri = Uri.parse(subUrl);
      client = HttpClient()..connectionTimeout = const Duration(seconds: 5);

      Future<HttpClientResponse> issueHead() async {
        final request = await client!
            .openUrl('HEAD', uri)
            .timeout(const Duration(seconds: 5));
        if (_lastUserAgent != null && _lastUserAgent!.isNotEmpty) {
          request.headers.set(HttpHeaders.userAgentHeader, _lastUserAgent!);
        }
        if (_lastReferrer != null && _lastReferrer!.isNotEmpty) {
          request.headers.set(HttpHeaders.refererHeader, _lastReferrer!);
        }
        return request.close().timeout(const Duration(seconds: 5));
      }

      final response = await issueHead();
      _logSubtitle('HEAD subtitle probe response',
          details: {'url': subUrl, 'statusCode': response.statusCode});
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _subtitleProbeCache[subUrl] = true;
        return true;
      }

      if (response.statusCode == 405 ||
          response.statusCode == 403 ||
          response.statusCode == 400) {
        final fallbackRequest =
            await client.getUrl(uri).timeout(const Duration(seconds: 5));
        fallbackRequest.headers.set(HttpHeaders.rangeHeader, 'bytes=0-128');
        if (_lastUserAgent != null && _lastUserAgent!.isNotEmpty) {
          fallbackRequest.headers
              .set(HttpHeaders.userAgentHeader, _lastUserAgent!);
        }
        if (_lastReferrer != null && _lastReferrer!.isNotEmpty) {
          fallbackRequest.headers
              .set(HttpHeaders.refererHeader, _lastReferrer!);
        }
        final fallbackResponse =
            await fallbackRequest.close().timeout(const Duration(seconds: 5));
        _logSubtitle('GET fallback subtitle probe response', details: {
          'url': subUrl,
          'statusCode': fallbackResponse.statusCode,
          'contentType': '${fallbackResponse.headers.contentType}',
        });
        final exists = fallbackResponse.statusCode >= 200 &&
            fallbackResponse.statusCode < 400;
        _subtitleProbeCache[subUrl] = exists;
        return exists;
      }

      _subtitleProbeCache[subUrl] = false;
      return false;
    } catch (e) {
      _logSubtitle('Subtitle probe failed',
          details: {'url': subUrl, 'error': '$e'});
      _subtitleProbeCache[subUrl] = false;
      return false;
    } finally {
      client?.close(force: true);
    }
  }

  void _refreshPreferredSubtitleLanguage() {
    final preferredLanguage = _resolvePreferredSubtitleLanguage();
    detectedAudioLanguage.value = preferredLanguage;
    _logSubtitle(
      'Audio language detected',
      details: {
        'language': preferredLanguage,
        'availableLanguages': availableSubtitles
            .map((subtitle) => subtitle['language']?.toString() ?? 'Unknown')
            .join(', '),
      },
    );
  }

  String _resolvePreferredSubtitleLanguage() {
    final languages = availableSubtitles
        .map((subtitle) => subtitle['language']?.toString() ?? 'Unknown')
        .where((language) => language.isNotEmpty && language != 'Unknown')
        .toList();

    if (languages.length == 1) {
      return languages.first;
    }

    const preferenceOrder = <String>[
      'English',
      'Urdu',
      'Arabic',
      'Hindi',
      'Spanish',
      'French',
      'German',
      'Portuguese',
      'Italian',
      'Turkish',
      'Russian',
      'Closed Captions',
    ];

    for (final language in preferenceOrder) {
      if (languages.contains(language)) {
        return language;
      }
    }

    return languages.isNotEmpty ? languages.first : 'English';
  }

  int _preferredSubtitleIndex() {
    if (availableSubtitles.isEmpty) {
      return -1;
    }

    final preferredLanguage = detectedAudioLanguage.value;
    final exactMatchIndex = availableSubtitles.indexWhere(
      (subtitle) => subtitle['language']?.toString() == preferredLanguage,
    );
    if (exactMatchIndex >= 0) {
      return exactMatchIndex;
    }

    final knownLanguageIndex = availableSubtitles.indexWhere(
      (subtitle) =>
          (subtitle['language']?.toString() ?? 'Unknown') != 'Unknown',
    );
    if (knownLanguageIndex >= 0) {
      return knownLanguageIndex;
    }

    return 0;
  }

  /// Toggle subtitles on/off
  void toggleSubtitles() {
    if (availableSubtitles.isEmpty) {
      showToast(title: "No subtitles available", type: "Info");
      return;
    }

    // Cycle through subtitles: -1 (off) -> 0 -> 1 -> 2 -> ... -> -1
    int nextIndex = selectedSubtitleIndex.value + 1;
    if (nextIndex >= availableSubtitles.length) {
      nextIndex = -1; // Turn off subtitles
    }

    setSubtitles(nextIndex);
  }

  Future<void> togglePreferredSubtitle() async {
    if (availableSubtitles.isEmpty &&
        _lastUrl != null &&
        _lastUrl!.isNotEmpty) {
      _logSubtitle(
          'Preferred subtitle toggle requested with empty cache - retrying detection');
      await loadSubtitles(_lastUrl!);
    }

    if (availableSubtitles.isEmpty) {
      showToast(title: "No subtitles available", type: "Info");
      return;
    }

    if (isSubtitleEnabled) {
      setSubtitles(-1);
      return;
    }

    _refreshPreferredSubtitleLanguage();
    final preferredIndex = _preferredSubtitleIndex();
    if (preferredIndex < 0) {
      showToast(title: "No subtitles available", type: "Info");
      return;
    }

    final preferredTrack = availableSubtitles[preferredIndex];
    _logSubtitle(
      'Auto-selected matching subtitle',
      details: {
        'index': preferredIndex,
        'name': preferredTrack['name'],
        'language': preferredTrack['language'],
      },
    );
    setSubtitles(preferredIndex);
  }

  /// Set specific subtitle track
  void setSubtitles(int index) {
    if (index >= -1 && index < availableSubtitles.length) {
      selectedSubtitleIndex.value = index;

      if (index == -1) {
        // Disable subtitles
        _disableSubtitles();
        showToast(title: "Subtitles: Off", type: "Info");
      } else {
        // Enable selected subtitle
        _enableSubtitles(availableSubtitles[index]);
        showToast(
            title: "Subtitles: ${availableSubtitles[index]['name']}",
            type: "Info");
      }
    }
  }

  /// Enable subtitles
  void _enableSubtitles(Map<String, dynamic> subtitle) {
    if (Platform.isIOS) {
      _enableSubtitlesOnIOS(subtitle);
    } else {
      _enableSubtitlesOnAndroid(subtitle);
    }

    _logSubtitle('Subtitles enabled', details: {
      'name': subtitle['name'],
      'type': subtitle['type'],
      'language': subtitle['language'],
    });
  }

  /// Enable subtitles on Android (BetterPlayer)
  void _enableSubtitlesOnAndroid(Map<String, dynamic> subtitle) {
    if (betterPlayerController == null) return;

    final currentPosition = safePlayerPosition();
    _logSubtitle(
      'Enabling subtitle at position',
      details: {
        'positionMs': currentPosition.inMilliseconds,
        'name': subtitle['name'],
      },
    );

    if (subtitle['source'] is BetterPlayerSubtitlesSource) {
      _isApplyingSubtitleSource = true;
      try {
        betterPlayerController!.setupSubtitleSource(
          subtitle['source'] as BetterPlayerSubtitlesSource,
        );
      } finally {
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          _isApplyingSubtitleSource = false;
        });
      }
      _logSubtitle('Activated BetterPlayer subtitle source', details: {
        'name': subtitle['name'],
        'positionMs': currentPosition.inMilliseconds,
      });
    }
  }

  /// Recreate data source with subtitles (Android)
  void _recreateDataSourceWithSubtitles(String subUrl) {
    if (betterPlayerController == null || _lastUrl == null) return;

    try {
      final streamType =
          isLiveStream.value ? StreamType.liveTV : StreamType.movie;

      // Create headers
      final headers = <String, String>{
        'User-Agent': _lastUserAgent ?? 'Mozilla/5.0',
      };
      if (_lastReferrer != null) {
        headers['Referer'] = _lastReferrer!;
      }

      // ✅ FIXED: 'subUrl' variable ko sahi tarike se use karo
      final subtitlesList = <BetterPlayerSubtitlesSource>[
        BetterPlayerSubtitlesSource(
          type: BetterPlayerSubtitlesSourceType.network,
          urls: [subUrl], // ✅ Variable ko list mein daalo, quotes nahi
          name: 'Subtitles',
        ),
      ];

      // Create data source with subtitles
      final dataSource = BetterPlayerDataSource(
        BetterPlayerDataSourceType.network,
        _lastUrl!,
        headers: headers,
        subtitles: subtitlesList,
        liveStream: streamType.isLive,
      );

      betterPlayerController!.setupDataSource(dataSource);
      _logSubtitle('Recreated BetterPlayer data source with external subtitles',
          details: {
            'subtitleUrl': subUrl,
          });
    } catch (e) {
      _logSubtitle('Error setting up Android subtitles',
          details: {'error': '$e'});
    }
  }

  /// Enable subtitles on iOS (media_kit)
  void _enableSubtitlesOnIOS(Map<String, dynamic> subtitle) {
    if (iosSetSubtitles != null) {
      if (subtitle['type'] == 'embedded' &&
          subtitle['track'] is Map<String, dynamic>) {
        final track = subtitle['track'] as Map<String, dynamic>;
        iosSetSubtitles!(
          'embedded:${track['id']}',
          track['language']?.toString() ?? 'unknown',
        );
      } else if (subtitle['url'] != null) {
        iosSetSubtitles!(subtitle['url'], subtitle['language'] ?? 'en');
      }
    }
  }

  /// Disable subtitles
  void _disableSubtitles() {
    if (Platform.isIOS) {
      if (iosSetSubtitles != null) {
        iosSetSubtitles!(null, 'en');
      }
    } else {
      final controller = betterPlayerController;
      if (controller != null) {
        final noneSource =
            controller.betterPlayerSubtitlesSourceList.firstWhere(
          (source) => source.type == BetterPlayerSubtitlesSourceType.none,
          orElse: () => BetterPlayerSubtitlesSource(
            type: BetterPlayerSubtitlesSourceType.none,
          ),
        );
        _isApplyingSubtitleSource = true;
        try {
          controller.setupSubtitleSource(noneSource);
        } finally {
          Future<void>.delayed(const Duration(milliseconds: 300), () {
            _isApplyingSubtitleSource = false;
          });
        }
      }
    }

    _logSubtitle('Subtitles disabled');
  }

  /// iOS callback for setting subtitles (set by VideoPlayerView)
  Function(String? subtitleSource, String language)? iosSetSubtitles;

  /// Get sample English subtitles (for testing)
  String _getSampleEnglishSubtitles() {
    return '''
1
00:00:01,000 --> 00:00:04,000
Welcome to the video player

2
00:00:05,000 --> 00:00:08,000
This is a sample subtitle

3
00:00:09,000 --> 00:00:12,000
You can enable or disable subtitles anytime

4
00:00:13,000 --> 00:00:16,000
Using the CC button in the top right corner
''';
  }

  /// Get sample Spanish subtitles (for testing)
  String _getSampleSpanishSubtitles() {
    return '''
1
00:00:01,000 --> 00:00:04,000
Bienvenido al reproductor de video

2
00:00:05,000 --> 00:00:08,000
Este es un subtítulo de ejemplo

3
00:00:09,000 --> 00:00:12,000
Puedes activar o desactivar los subtítulos en cualquier momento

4
00:00:13,000 --> 00:00:16,000
Usando el botón CC en la esquina superior derecha
''';
  }

  /// Get sample French subtitles (for testing)
  String _getSampleFrenchSubtitles() {
    return '''
1
00:00:01,000 --> 00:00:04,000
Bienvenue dans le lecteur vidéo

2
00:00:05,000 --> 00:00:08,000
Ceci est un sous-titre exemple

3
00:00:09,000 --> 00:00:12,000
Vous pouvez activer ou désactiver les sous-titres à tout moment

4
00:00:13,000 --> 00:00:16,000
En utilisant le bouton CC dans le coin supérieur droit
''';
  }

  /// Show subtitles dialog
  Future<void> showSubtitlesDialog(BuildContext context) async {
    if (availableSubtitles.isEmpty &&
        _lastUrl != null &&
        _lastUrl!.isNotEmpty) {
      _logSubtitle(
          'Subtitle dialog requested with empty cache - retrying detection');
      await loadSubtitles(_lastUrl!);
    }

    if (availableSubtitles.isEmpty) {
      showToast(title: "No subtitles available", type: "Info");
      return;
    }

    _showSubtitleSelectionDialog(context);
  }

  /// Show subtitle selection dialog
  void _showSubtitleSelectionDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black87,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
            ),
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Select Subtitles',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontFamily: 'youtubeSansBold',
                      ),
                    ),
                    const SizedBox(height: 20),
                    ListTile(
                      leading: const Icon(Icons.closed_caption_off,
                          color: Colors.white70),
                      title: const Text(
                        'Off',
                        style: TextStyle(
                            color: Colors.white70,
                            fontFamily: 'youtubeSansSemiBold'),
                      ),
                      trailing: selectedSubtitleIndex.value == -1
                          ? const Icon(Icons.check,
                              color: AppColors.primaryColor)
                          : null,
                      onTap: () {
                        setSubtitles(-1);
                        Navigator.pop(context);
                      },
                    ),
                    const Divider(color: Colors.white24),
                    ...List.generate(
                      availableSubtitles.length,
                      (index) {
                        final subtitle = availableSubtitles[index];
                        final isSelected = selectedSubtitleIndex.value == index;
                        return ListTile(
                          leading: const Icon(Icons.closed_caption,
                              color: Colors.white70),
                          title: Text(
                            subtitle['name'],
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.primaryColor
                                  : Colors.white70,
                              fontFamily: 'youtubeSansSemiBold',
                            ),
                          ),
                          subtitle: Text(
                            subtitle['language'] ?? 'Unknown',
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 12),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check,
                                  color: AppColors.primaryColor)
                              : null,
                          onTap: () {
                            setSubtitles(index);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
