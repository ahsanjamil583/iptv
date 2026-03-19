import 'dart:async';
import 'dart:io';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:fl_pip/fl_pip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:native_device_orientation/native_device_orientation.dart';
import 'package:quick_iptv_player/components/image_custom_widget.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/views/video_player_views/ios_video_player_widget.dart';
import 'package:quick_iptv_player/views/video_player_views/widgets/playback_error_widget.dart';
import 'package:quick_iptv_player/views/video_player_views/widgets/volume_slider_widget.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../app_constant.dart';
import '../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../models/recently_watched_model.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../services/cast_service.dart';
import '../../services/pip_service.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/favorite_view_model.dart';
import '../../view_models/login_view_model.dart';
import '../../view_models/video_player_view_model.dart';
import 'widgets/bottom_widget.dart';
import 'widgets/buffer_indicator_widget.dart';
import 'widgets/controls_background_widget.dart';
import 'widgets/duration_slider_widget.dart';
import 'widgets/name_text_widget.dart';
import 'widgets/top_buttons_widget.dart';

class VideoPlayerView extends StatefulWidget {
  const VideoPlayerView({super.key});

  @override
  State<VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends State<VideoPlayerView>
    with WidgetsBindingObserver {
  static const Duration _controlsAutoHideAfterRotation = Duration(seconds: 3);

  VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final CastService _castService = Get.find();
  final LoginViewModel _loginViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  var arguments = Get.arguments;

  // argument 6 and 7 for httpReferrer and httpUserAgent

  bool havePiPMode = false;

  DateTime? _videoStartTime;

  // iOS video player
  GlobalKey<IosVideoPlayerWidgetState>? _iosPlayerKey;
  String? _currentVideoUrl;
  String? _httpReferrer;
  String? _httpUserAgent;

  // EPG overlay state (live TV only)
  // Overlay defaults to open in landscape — user must explicitly close it
  bool _showEpgOverlay = true;
  String? _epgSelectedCategory;
  int _epgTabIndex = 0; // 0=All, 1=Recent, 2=Favorites
  String _epgSearchQuery = '';
  final TextEditingController _epgSearchController = TextEditingController();
  late List<DateTime> _epgTimeSlots;

  // Auto-skip state for live TV when channel fails
  Timer? _autoSkipTimer;
  int _autoSkipCountdown = 0;
  bool _isAutoSkipping = false;
  Orientation? _lastKnownOrientation;
  Orientation? _visibleOrientation;
  Timer? _orientationDebounceTimer;
  StreamSubscription<NativeDeviceOrientation>? _deviceOrientationSubscription;
  bool _isClosingPlayer = false;
  bool _pausedLocallyForCast = false;
  bool _shouldResumeAfterCast = false;

  static const Duration _rotationTransitionDelay = Duration(milliseconds: 180);

  bool get _hasRequiredArguments =>
      arguments is List && (arguments as List).length >= 6;

  int? _readIndexArg(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  void _handleInvalidArguments() {
    debugPrint('[VideoPlayer] Invalid route arguments: $arguments');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      Get.snackbar(
        'Playback Error',
        'This video could not be opened because its route arguments are incomplete.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      Get.back();
    });
  }

  void _setupPipListeners() {
    if (Platform.isAndroid) {
      SystemChannels.lifecycle.setMessageHandler((msg) async {
        if (msg == AppLifecycleState.paused.toString()) {
          if (_castService.isCasting.value || _castService.isConnecting.value) {
            debugPrint(
              '[VideoPlayer] App paused while casting - keep the player screen open so the local cast proxy stays alive',
            );
          } else {
            debugPrint('[VideoPlayer] App paused - PiP active');
            videoPlayerViewModel.setPipMode(true);
          }
        } else if (msg == AppLifecycleState.resumed.toString()) {
          debugPrint('[VideoPlayer] App resumed - PiP exited');
          videoPlayerViewModel.setPipMode(false);
        }
        return msg;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (arguments is List) {
      arguments = List<dynamic>.from(arguments as List);
    }
    if (!_hasRequiredArguments) {
      _handleInvalidArguments();
      return;
    }

    // Generate EPG time slots
    final now = DateTime.now();
    final minutes = now.minute < 30 ? 0 : 30;
    final base = DateTime(now.year, now.month, now.day, now.hour, minutes);
    _epgTimeSlots =
        List.generate(2, (i) => base.add(Duration(minutes: i * 30)));
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'video_player_screen');

    // ✅ Track screen view
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'video_player_screen');

    checkPipMode();
    _configureAndroidAutoPip();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupPipListeners();
    });

    // Defer observable updates to avoid "setState during build" error
    // when navigating from EPG view with Obx widgets
    WidgetsBinding.instance.addPostFrameCallback((_) {
      videoPlayerViewModel.videoPlayerClosed.value = false;
      videoPlayerViewModel.configurePlayerContext(
        type: arguments[3],
        title: arguments[2],
        thumbnail: arguments[1],
        keyValue: arguments[4],
        index: _readIndexArg(arguments[5]),
        currentUrl: arguments[0],
      );
      // Sync EPG overlay state from ViewModel (toggled by bottom grid button)
      videoPlayerViewModel.showEpgOverlay.value = _showEpgOverlay;

      // ✅ Track video started after player initializes
      _trackVideoStarted();
    });

    _listen(videoPlayerViewModel.checkResume, (_) {});
    _listen(videoPlayerViewModel.visibleControls, (_) {});
    _listen(videoPlayerViewModel.lockVideoPlayer, (_) {});
    _listen(videoPlayerViewModel.selectedAspectRatio, (_) {});
    _listen(videoPlayerViewModel.aspectRatioValue, (_) {});
    _listen(videoPlayerViewModel.isInPipMode, (_) {});
    _listen(videoPlayerViewModel.isFullscreen, (_) {});
    _listen(_loginViewModel.gotLiveTvData, (_) {});
    _listen(_castService.isConnecting, (_) => _handleCastStateChanged());
    _listen(_castService.isCasting, (_) => _handleCastStateChanged());
    _listen(_castService.remotePlayerState, (_) => _handleRemoteCastPlayback());
    _listen(_castService.castingDeviceName, (_) {});

    // Listen for EPG overlay toggle from bottom controls (grid button)
    _listen(videoPlayerViewModel.showEpgOverlay, (dynamic value) {
      final overlayValue = value == true;
      if (_showEpgOverlay != overlayValue) {
        _setEpgOverlayVisible(overlayValue);
        debugPrint(
            '[VideoPlayer] EPG overlay synced from ViewModel: $overlayValue');
      }
    });

    // Listen for playback errors to trigger auto-skip for live TV
    _listen(videoPlayerViewModel.playbackError, (dynamic value) {
      final hasError = value == true;
      if (hasError &&
          arguments[3] == "live tv" &&
          videoPlayerViewModel.retryCount.value >=
              videoPlayerViewModel.maxRetries.value &&
          !_isAutoSkipping &&
          mounted) {
        debugPrint(
            '[VideoPlayer] Max retries reached - starting auto-skip countdown');
        _startAutoSkipCountdown();

        // ✅ Track error
        firebaseEventViewModel.trackError(
          errorType: 'playback_error',
          errorMessage: 'Max retries reached for channel',
        );
      }
    });

    videoPlayerViewModel.hideControlsTimer();
    videoPlayerViewModel.bufferingVideoTimer = Timer(Duration.zero, () {});

    videoPlayerViewModel.getVolumeData();
    videoPlayerViewModel.getSystemBrightness();
    WakelockPlus.enable();
    unawaited(videoPlayerViewModel.applyPlayerAutoRotationPolicy());
    _startDeviceOrientationListener();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncOrientationWithContext(force: true);
    });

    // Parse httpReferrer/httpUserAgent from arguments
    // httpReferrer/httpUserAgent are at index 7/8 if fallback URLs are present, else 6/7
    if (arguments.length > 6 && arguments[6] is List<String>) {
      _httpReferrer = arguments.length > 7 ? arguments[7] : null;
      _httpUserAgent = arguments.length > 8 ? arguments[8] : null;
    } else {
      _httpReferrer = arguments.length > 6 ? arguments[6] : null;
      _httpUserAgent = arguments.length > 7 ? arguments[7] : null;
    }

    _currentVideoUrl = arguments[0];

    if (Platform.isIOS) {
      // iOS uses media_kit player
      _iosPlayerKey = GlobalKey<IosVideoPlayerWidgetState>();

      // ✅ NEW: Set subtitle callback
      videoPlayerViewModel.iosSetSubtitles = (source, language) {
        _iosPlayerKey?.currentState?.setSubtitles(source, language);
      };
      videoPlayerViewModel.updateIosEmbeddedSubtitleTracks(const []);

      // Defer observable updates to post-frame to avoid build conflicts
      WidgetsBinding.instance.addPostFrameCallback((_) {
        videoPlayerViewModel.checkResume.value = true;
        videoPlayerViewModel.isBuffering.value = true;

        _verifyControlsAfterDelay();
      });

      // Wire up iOS player control callbacks
      videoPlayerViewModel.iosPlay = () => _iosPlayerKey?.currentState?.play();
      videoPlayerViewModel.iosPause =
          () => _iosPlayerKey?.currentState?.pause();
      videoPlayerViewModel.iosSeekTo =
          (seconds) => _iosPlayerKey?.currentState?.seekTo(seconds);
      videoPlayerViewModel.iosSeekForward =
          (seconds) => _iosPlayerKey?.currentState?.seekForward(seconds);
      videoPlayerViewModel.iosSeekBackward =
          (seconds) => _iosPlayerKey?.currentState?.seekBackward(seconds);
      videoPlayerViewModel.iosChangeMedia =
          (url) => _iosPlayerKey?.currentState?.changeMedia(url);
      videoPlayerViewModel.lastUrlForIos = _currentVideoUrl;
    } else {
      // Android uses better_player
      // Defer to post-frame to avoid setState during build conflicts
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Set fallback URLs if provided (for format compatibility)
        if (arguments.length > 6 && arguments[6] is List<String>) {
          videoPlayerViewModel.setFallbackUrls(arguments[6] as List<String>);
        } else {
          videoPlayerViewModel.clearFallbackUrls();
        }

        videoPlayerViewModel.checkResumeVideo(
          videoPath: arguments[0],
          name: arguments[2],
          httpReferrer: _httpReferrer,
          httpUserAgent: _httpUserAgent,
        );
        _verifyControlsAfterDelay();
      });
    }
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
  }

  void _startDeviceOrientationListener() {
    _deviceOrientationSubscription?.cancel();
    _deviceOrientationSubscription = NativeDeviceOrientationCommunicator()
        .onOrientationChanged(useSensor: true)
        .listen((deviceOrientation) {
      if (!mounted || videoPlayerViewModel.videoPlayerClosed.value) {
        return;
      }

      final orientation = switch (deviceOrientation) {
        NativeDeviceOrientation.landscapeLeft ||
        NativeDeviceOrientation.landscapeRight =>
          Orientation.landscape,
        NativeDeviceOrientation.portraitUp ||
        NativeDeviceOrientation.portraitDown =>
          Orientation.portrait,
        NativeDeviceOrientation.unknown => null,
      };

      if (orientation == null) {
        return;
      }

      _queueOrientationSync(orientation);
    });
  }

  // ✅ Track video started
  void _listen(dynamic rx, void Function(dynamic value) onData) {
    _subscriptions.add(rx.listen((value) {
      if (!mounted) {
        return;
      }
      onData(value);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {});
        }
      });
    }));
  }

  Future<void> _handleCastStateChanged() async {
    final isConnecting = _castService.isConnecting.value;
    final isCasting = _castService.isCasting.value;
    final pipService = Get.find<PipService>();

    unawaited(pipService.setAutoPipEnabled(!isConnecting && !isCasting));

    if ((isConnecting || isCasting) && !_pausedLocallyForCast) {
      _shouldResumeAfterCast = videoPlayerViewModel.isPlaying.value;
      _pausedLocallyForCast = true;
      videoPlayerViewModel.visibleControls.value = true;
      videoPlayerViewModel.hideControlsTimer();
      debugPrint(
        '[VideoPlayer] Cast handoff started; pausing local playback '
        '| isConnecting=$isConnecting, isCasting=$isCasting',
      );
      await videoPlayerViewModel.safePause(
        allowDuringFullscreenTransition: true,
      );
    } else if (!isConnecting && !isCasting && _pausedLocallyForCast) {
      final shouldResume = _shouldResumeAfterCast;
      _pausedLocallyForCast = false;
      _shouldResumeAfterCast = false;

      debugPrint(
        '[VideoPlayer] Cast ended; restoring local playback state '
        '| shouldResume=$shouldResume',
      );

      if (shouldResume &&
          mounted &&
          !videoPlayerViewModel.videoPlayerClosed.value) {
        await videoPlayerViewModel.safePlay(
          allowDuringFullscreenTransition: true,
        );
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _handleRemoteCastPlayback() async {
    final remoteState = _castService.remotePlayerState.value;
    final isRemotePlaying =
        remoteState == 'PLAYING' || remoteState == 'BUFFERING';

    if ((_castService.isCasting.value || _castService.isConnecting.value) &&
        isRemotePlaying &&
        videoPlayerViewModel.isPlaying.value) {
      debugPrint(
        '[VideoPlayer] Remote cast playback active; forcing local player pause',
      );
      await videoPlayerViewModel.safePause(
        allowDuringFullscreenTransition: true,
      );
    }
  }

  void _trackVideoStarted() {
    _videoStartTime = DateTime.now();

    firebaseEventViewModel.trackVideoStarted(
      videoId: arguments[4]?.toString() ?? 'unknown',
      videoType: arguments[3]?.toString() ?? 'unknown',
      videoName: arguments[2]?.toString() ?? 'unknown',
      category: arguments[4]?.toString() ?? 'unknown',
    );
  }

  // ✅ Track video completed
  void _trackVideoCompleted() {
    if (_videoStartTime == null) return;

    final watchTime = DateTime.now().difference(_videoStartTime!).inSeconds;

    firebaseEventViewModel.trackVideoCompleted(
      videoId: arguments[4]?.toString() ?? 'unknown',
      videoType: arguments[3]?.toString() ?? 'unknown',
      videoName: arguments[2]?.toString() ?? 'unknown',
      watchTimeSeconds: watchTime,
    );
  }

  checkPipMode() async {
    havePiPMode = await FlPiP().isAvailable;
  }

  Future<void> _configureAndroidAutoPip() async {
    if (!Platform.isAndroid) {
      return;
    }

    final available = await FlPiP().isAvailable;
    if (!mounted || !available) {
      return;
    }

    final castActive =
        _castService.isConnecting.value || _castService.isCasting.value;
    await Get.find<PipService>().setAutoPipEnabled(!castActive);
    await FlPiP().enable(
      ios: const FlPiPiOSConfig(),
      android: const FlPiPAndroidConfig(
        aspectRatio: Rational.landscape(),
        enabledWhenBackground: true,
      ),
    );
  }

  // ✅ YAHAN PE NAYA METHOD ADD KAREN (line 90 ke baad):
  void _verifyControlsAfterDelay() {
    // 2 seconds delay to let player initialize
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        videoPlayerViewModel.verifyControls();

        // ScaffoldMessenger se notification bhi dein
        // ScaffoldMessenger.of(context).showSnackBar(
        //   const SnackBar(
        //     content: Text('✅ Player controls verified! Check console.'),
        //     duration: Duration(seconds: 2),
        //     backgroundColor: Colors.green,
        //   ),
        // );
      }
    });
  }

  void _syncOrientationFromViewMetrics() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) {
      return;
    }
    final view = views.first;

    final logicalSize = view.physicalSize / view.devicePixelRatio;
    if (logicalSize.isEmpty) {
      return;
    }

    final orientation = logicalSize.width >= logicalSize.height
        ? Orientation.landscape
        : Orientation.portrait;
    _queueOrientationSync(orientation);
  }

  void _syncOrientationWithContext({bool force = false}) {
    if (!mounted) {
      return;
    }

    _queueOrientationSync(
      MediaQuery.orientationOf(context),
      force: force,
    );
  }

  void _queueOrientationSync(
    Orientation orientation, {
    bool force = false,
  }) {
    if (!force &&
        _lastKnownOrientation == orientation &&
        _visibleOrientation == orientation) {
      return;
    }

    _lastKnownOrientation = orientation;
    debugPrint(
      '[VideoPlayer] Orientation changed | orientation=$orientation force=$force',
    );

    _orientationDebounceTimer?.cancel();

    Future<void> applyOrientationChange() async {
      if (!mounted) {
        return;
      }

      videoPlayerViewModel.showControlsTemporarily(
        delay: _controlsAutoHideAfterRotation,
      );

      setState(() {
        _visibleOrientation = orientation;
      });

      await videoPlayerViewModel.syncPlayerOrientationToDevice(
        orientation,
        force: force,
      );
    }

    if (force || _visibleOrientation == null) {
      unawaited(applyOrientationChange());
      return;
    }

    _orientationDebounceTimer = Timer(
      _rotationTransitionDelay,
      () => unawaited(applyOrientationChange()),
    );
  }

  void _setEpgOverlayVisible(bool visible) {
    if (!mounted) {
      return;
    }

    debugPrint('[VideoPlayer] EPG overlay visibility -> $visible');

    if (_showEpgOverlay != visible) {
      setState(() => _showEpgOverlay = visible);
    }

    if (videoPlayerViewModel.showEpgOverlay.value != visible) {
      videoPlayerViewModel.showEpgOverlay.value = visible;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, FormData? result) async {
        if (didPop) {
          return;
        }
        if (!videoPlayerViewModel.lockVideoPlayer.value) {
          // ✅ Track video closed
          _trackVideoCompleted();
          videoPlayerViewModel.videoPlayerClosed.value = true;

          // Save resume position for movies
          await videoPlayerViewModel.pause();
          if (Platform.isIOS) {
            // iOS: resume position is already tracked via sliderValue from onProgress
            final posSeconds = videoPlayerViewModel.sliderValue.value;
            if (posSeconds >= 60 && arguments[3] == "movies") {
              videoPlayerViewModel.addToResumeVideo(
                key: arguments[4],
                index: arguments[5],
                name: arguments[2],
                type: 'movies',
                dataType: 'continueWatchingMovies',
                context: context,
                duration: posSeconds,
              );
            }
          } else if (videoPlayerViewModel.hasActiveController) {
            final pos = videoPlayerViewModel.safePlayerPosition();
            if (pos.inMinutes >= 1 && arguments[3] == "movies") {
              videoPlayerViewModel.addToResumeVideo(
                key: arguments[4],
                index: arguments[5],
                name: arguments[2],
                type: 'movies',
                dataType: 'continueWatchingMovies',
                context: context,
                duration: videoPlayerViewModel.sliderValue.value,
              );
            }
          }

          videoPlayerViewModel.bufferingVideoTimer?.cancel();
          _autoSkipTimer?.cancel();
          VolumeController.instance.removeListener();
          WakelockPlus.disable();
          videoPlayerViewModel.resetAllValues();

          if (Platform.isIOS) {
            // Dispose media_kit player first to release the native view controller
            // that only supports landscape, then change orientation
            await _iosPlayerKey?.currentState?.disposePlayer();
            await Future.delayed(const Duration(milliseconds: 100));
          }

          await videoPlayerViewModel.applyAppOrientationPolicy();
          await Future<void>.delayed(const Duration(milliseconds: 300));
          if (mounted) {
            Get.back();
          }
        }
      },
      child: Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: videoPlayerViewModel.checkResume.value
              ? bodyWidget()
              : const Offstage()),
    );
  }

  Future<void> _handleClosePlayer() async {
    if (_isClosingPlayer || !mounted) {
      return;
    }

    _isClosingPlayer = true;
    try {
      _trackVideoCompleted();
      videoPlayerViewModel.videoPlayerClosed.value = true;

      await videoPlayerViewModel.pause();
      if (Platform.isIOS) {
        final posSeconds = videoPlayerViewModel.sliderValue.value;
        if (posSeconds >= 60 && arguments[3] == "movies") {
          videoPlayerViewModel.addToResumeVideo(
            key: arguments[4],
            index: arguments[5],
            name: arguments[2],
            type: 'movies',
            dataType: 'continueWatchingMovies',
            context: context,
            duration: posSeconds,
          );
        }
      } else if (videoPlayerViewModel.hasActiveController) {
        final pos = videoPlayerViewModel.safePlayerPosition();
        if (pos.inMinutes >= 1 && arguments[3] == "movies") {
          videoPlayerViewModel.addToResumeVideo(
            key: arguments[4],
            index: arguments[5],
            name: arguments[2],
            type: 'movies',
            dataType: 'continueWatchingMovies',
            context: context,
            duration: videoPlayerViewModel.sliderValue.value,
          );
        }
      }

      videoPlayerViewModel.bufferingVideoTimer?.cancel();
      _autoSkipTimer?.cancel();
      VolumeController.instance.removeListener();
      WakelockPlus.disable();
      videoPlayerViewModel.resetAllValues();

      if (Platform.isIOS) {
        await _iosPlayerKey?.currentState?.disposePlayer();
        await Future.delayed(const Duration(milliseconds: 100));
      }

      await videoPlayerViewModel.applyAppOrientationPolicy();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        Get.back();
      }
    } finally {
      _isClosingPlayer = false;
    }
  }

  // --- Auto-skip methods for live TV ---
  void _startAutoSkipCountdown() {
    if (_isAutoSkipping || !mounted) return;
    _autoSkipTimer?.cancel();
    setState(() {
      _isAutoSkipping = true;
      _autoSkipCountdown = 3;
    });
    _autoSkipTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _autoSkipCountdown--);
      if (_autoSkipCountdown <= 0) {
        timer.cancel();
        _playNextChannel();
      }
    });
  }

  void _playNextChannel() {
    if (!mounted) return;
    final loginViewModel = Get.find<LoginViewModel>();
    final currentCategory = arguments[4];
    final currentIndex = arguments[5] as int;

    final channels = loginViewModel.liveTvDetailAllData[currentCategory];
    if (channels == null || channels.isEmpty) {
      setState(() => _isAutoSkipping = false);
      return;
    }

    // Move to next channel (wrap around)
    final nextIndex = (currentIndex + 1) % channels.length;
    final nextChannel = channels[nextIndex];
    debugPrint(
        '[VideoPlayer] Auto-skipping to next channel: ${nextChannel.name} (index $nextIndex)');

    // ✅ Track channel change
    firebaseEventViewModel.trackChannelChange(
      channelName: nextChannel.name,
      category: currentCategory,
      channelId: nextChannel.streamId.toString(),
    );

    setState(() => _isAutoSkipping = false);

    // Build new video URL
    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: nextChannel.streamId,
      m3uPlayUrl: nextChannel.m3uPlayUrl,
      streamType: "live tv",
    );

    // Update arguments for new channel
    arguments[0] = videoUrl;
    arguments[2] = nextChannel.name;
    arguments[5] = nextIndex;
    videoPlayerViewModel.updateCurrentMedia(
      title: nextChannel.name,
      thumbnail: nextChannel.logo.toString(),
      currentUrl: videoUrl,
      keyValue: arguments[4],
      index: nextIndex,
    );

    // Reset retry count and playback error
    videoPlayerViewModel.retryCount.value = 0;
    videoPlayerViewModel.playbackError.value = false;

    // Re-initialize player with new channel
    if (Platform.isIOS) {
      _iosPlayerKey?.currentState?.changeMedia(videoUrl);
    } else {
      videoPlayerViewModel.initializeVideoPlayer(
        videoUrl: videoUrl,
        httpReferrer: nextChannel.httpReferrer,
        httpUserAgent: nextChannel.httpUserAgent,
      );
    }
  }

  Future<void> _playNextEpisode() async {
    final currentSeriesIndex = _readIndexArg(arguments[5]);
    final currentUrl = arguments[0]?.toString();

    debugPrint(
      '[VideoPlayer][NextEpisode] Tap received | '
      'seriesIndex=$currentSeriesIndex '
      'currentUrl=$currentUrl '
      'hasNext=${videoPlayerViewModel.hasNextEpisode.value} '
      'payload=${videoPlayerViewModel.nextEpisodePayload}',
    );

    final hasPayload = videoPlayerViewModel.ensureNextEpisodePayload(
      keyValue: arguments[4],
      seriesIndex: currentSeriesIndex,
      currentUrl: currentUrl,
    );

    if (!hasPayload || !mounted) {
      debugPrint(
        '[VideoPlayer][NextEpisode] Ignored tap - next payload unavailable after rebuild | '
        'key=${arguments[4]} index=$currentSeriesIndex url=$currentUrl',
      );
      return;
    }

    final stablePayload = videoPlayerViewModel.activeNextEpisodePayload;
    if (stablePayload == null) {
      debugPrint(
        '[VideoPlayer][NextEpisode] Ignored tap - no stable payload available | '
        'key=${arguments[4]} index=$currentSeriesIndex url=$currentUrl',
      );
      return;
    }

    final nextEpisode = Map<String, dynamic>.from(stablePayload);
    final nextUrl = (nextEpisode['videoUrl'] ?? '').toString();

    if (nextUrl.isEmpty) {
      debugPrint(
        '[VideoPlayer][NextEpisode] Ignored tap - next URL unavailable | '
        'payload=$nextEpisode',
      );
      return;
    }

    final nextTitle = (nextEpisode['title'] ?? arguments[2]).toString();
    final nextThumb = (nextEpisode['thumbnail'] ?? arguments[1]).toString();
    final nextParentIndex = nextEpisode['parentIndex'] is int
        ? nextEpisode['parentIndex'] as int
        : currentSeriesIndex;

    debugPrint(
      '[VideoPlayer][NextEpisode] Playing next episode | '
      'title=$nextTitle '
      'url=$nextUrl '
      'episodeId=${nextEpisode['episodeId']} '
      'parentIndex=$nextParentIndex '
      'nextFlatIndex=${nextEpisode['nextFlatIndex']} '
      'totalEpisodes=${nextEpisode['totalEpisodes']}',
    );

    setState(() {
      arguments[0] = nextUrl;
      arguments[1] = nextThumb;
      arguments[2] = nextTitle;
      if (nextParentIndex != null) {
        arguments[5] = nextParentIndex;
      }
    });

    _currentVideoUrl = nextUrl;

    videoPlayerViewModel.visibleControls.value = false;
    videoPlayerViewModel.showVolumeOverlay.value = false;
    videoPlayerViewModel.playbackError.value = false;
    videoPlayerViewModel.resumeVideo.value = false;

    videoPlayerViewModel.updateCurrentMedia(
      title: nextTitle,
      thumbnail: nextThumb,
      currentUrl: nextUrl,
      keyValue: arguments[4],
      index: nextParentIndex,
    );

    if (Platform.isIOS) {
      videoPlayerViewModel.lastUrlForIos = nextUrl;
      _iosPlayerKey?.currentState?.changeMedia(nextUrl);
    } else {
      await videoPlayerViewModel.initializeVideoPlayer(
        videoUrl: nextUrl,
        duration: 0.0,
        httpReferrer: _httpReferrer,
        httpUserAgent: _httpUserAgent,
      );
    }

    final refreshed = videoPlayerViewModel.ensureNextEpisodePayload(
      keyValue: arguments[4],
      seriesIndex: nextParentIndex,
      currentUrl: nextUrl,
    );

    debugPrint(
      '[VideoPlayer][NextEpisode] Next payload refreshed after switch | '
      'success=$refreshed payload=${videoPlayerViewModel.nextEpisodePayload}',
    );

    videoPlayerViewModel.visibleControls.value = true;
    videoPlayerViewModel.hideControlsTimer();
  }

  void _cancelAutoSkip() {
    _autoSkipTimer?.cancel();
    setState(() {
      _isAutoSkipping = false;
      _autoSkipCountdown = 0;
    });
  }

  @override
  void dispose() {
    _autoSkipTimer?.cancel();
    _orientationDebounceTimer?.cancel();
    _deviceOrientationSubscription?.cancel();
    _epgSearchController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    if (Platform.isAndroid) {
      Get.find<PipService>().setAutoPipEnabled(false);
      FlPiP().disable();
    }
    videoPlayerViewModel.setPipMode(false);
    unawaited(videoPlayerViewModel.applyAppOrientationPolicy());
    WakelockPlus.disable();
    super.dispose();
  }

  Widget _buildChannelTitleDropdown() {
    if (videoPlayerViewModel.lockVideoPlayer.value ||
        !videoPlayerViewModel.visibleControls.value ||
        MediaQuery.orientationOf(context) == Orientation.landscape) {
      return const Offstage();
    }

    final keyValue = arguments[4];
    final index = arguments[5];
    final channelList = _loginViewModel.liveTvDetailAllData[keyValue];
    if (channelList == null ||
        channelList.isEmpty ||
        index is! int ||
        index >= channelList.length) {
      return const Offstage();
    }
    final selectedChannel = channelList[index];

    return Positioned(
      top: 80.0,
      left: 0.0,
      right: 0.0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PopupMenuButton<Map<String, String>>(
            offset: const Offset(0, 40),
            color: Colors.black87,
            tooltip: 'Select Channel',
            onSelected: (channel) async {
              final selectedIndex = int.parse(channel['index']!);
              final channelData = channelList[selectedIndex];

              final videoUrl = _loginViewModel.buildStreamUrl(
                streamId: channelData.streamId,
                m3uPlayUrl: channelData.m3uPlayUrl,
                streamType: "live tv",
              );

              final name = channelData.name;
              videoPlayerViewModel.updateCurrentMedia(
                title: name,
                thumbnail: channelData.logo.toString(),
                currentUrl: videoUrl,
                keyValue: arguments[4],
                index: selectedIndex,
              );

              if (Platform.isIOS) {
                // iOS: switch channel on the media_kit player directly
                _currentVideoUrl = videoUrl;
                videoPlayerViewModel.lastUrlForIos = videoUrl;
                _iosPlayerKey?.currentState?.changeMedia(videoUrl);
              } else {
                // Android: let the view model handle disposal/re-init safely.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  videoPlayerViewModel.checkResumeVideo(
                      videoPath: videoUrl, name: name);
                });
              }

              videoPlayerViewModel.videoPlayerClosed.value = false;

              setState(() {
                arguments[0] = videoUrl;
                arguments[2] = name;
                arguments[5] = selectedIndex;
              });
            },
            itemBuilder: (BuildContext context) {
              return List.generate(channelList.length, (i) {
                final channel = channelList[i];
                return PopupMenuItem<Map<String, String>>(
                  value: {
                    'name': channel.name,
                    'image': channel.logo.toString(),
                    'index': i.toString(),
                  },
                  child: Row(
                    children: [
                      Image.network(
                        channel.logo.toString(),
                        height: 24.0,
                        width: 24.0,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(Icons.broken_image,
                              size: 24.0, color: Colors.grey);
                        },
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          channel.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                );
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      selectedChannel.name,
                      style: const TextStyle(
                        fontSize: 16.0,
                        color: AppColors.whiteColor,
                        fontFamily: 'youtubeSansBold',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  const Icon(Icons.arrow_drop_down,
                      size: 40, color: AppColors.whiteColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget bodyWidget() {
    // Check if player is ready based on platform
    final bool isPlayerReady = Platform.isIOS
        ? _iosPlayerKey != null
        : videoPlayerViewModel.hasActiveController;

    if (!isPlayerReady || videoPlayerViewModel.videoPlayerClosed.value) {
      return const Offstage();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return OrientationBuilder(
          builder: (context, orientation) {
            final effectiveOrientation = _visibleOrientation ?? orientation;
            final isLandscape = effectiveOrientation == Orientation.landscape;
            final isLiveTv = arguments[3] == "live tv";
            final showSidePanel = isLandscape && isLiveTv && _showEpgOverlay;
            final availableWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.of(context).size.width;

            return SizedBox.expand(
              child: Stack(
                children: [
                  // The core player layer.
                  // Uses Positioned to shrink/shift out of the way when the landscape side panel is open.
                  AnimatedPositioned(
                    duration: _rotationTransitionDelay,
                    curve: Curves.easeOutCubic,
                    left: showSidePanel ? availableWidth * 0.28 : 0,
                    top: 0,
                    bottom: 0,
                    right: 0,
                    child: _buildPlayerStack(),
                  ),

                  // Landscape side panel layer (takes left 28%)
                  if (showSidePanel)
                    AnimatedPositioned(
                      duration: _rotationTransitionDelay,
                      curve: Curves.easeOutCubic,
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: availableWidth * 0.28,
                      child: _buildEpgSidePanel(),
                    ),

                  // Portrait overlay layer
                  if (!isLandscape && isLiveTv && _showEpgOverlay)
                    _buildEpgOverlay(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// The player area with all controls stacked on top
  Widget _buildPlayerStack() {
    final activeController = videoPlayerViewModel.activeBetterPlayerController;
    final renderAspectRatio = videoPlayerViewModel.getEffectiveAspectRatio();
    final fittedChildHeight = 1000.0;
    final fittedChildWidth = fittedChildHeight * renderAspectRatio;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        InkWell(
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          focusColor: Colors.transparent,
          splashColor: Colors.transparent,
          onTap: videoPlayerViewModel.toggleControlsVisibility,
          child: SizedBox.expand(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportSize = Size(
                  constraints.maxWidth.isFinite
                      ? constraints.maxWidth
                      : MediaQuery.of(context).size.width,
                  constraints.maxHeight.isFinite
                      ? constraints.maxHeight
                      : MediaQuery.of(context).size.height,
                );
                final playerSize = _calculatePlayerSizeForViewport(
                  viewportSize,
                  renderAspectRatio,
                );

                return Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    width: playerSize.width,
                    height: playerSize.height,
                    child: FittedBox(
                      fit: videoPlayerViewModel.getBoxFitForCurrentMode(),
                      alignment: Alignment.center,
                      child: ClipRect(
                        child: SizedBox(
                          width: fittedChildWidth,
                          height: fittedChildHeight,
                          child: Platform.isIOS
                              ? _buildIosPlayer()
                              : (activeController == null
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: AppColors.primaryColor,
                                      ),
                                    )
                                  : BetterPlayer(
                                      controller: activeController,
                                    )),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const ControlsBackgroundWidget(),
        TopButtonsWidget(
          type: arguments[3],
          onClosePressed: _handleClosePlayer,
        ),
        (arguments[3] == "live tv")
            ? _buildChannelTitleDropdown()
            : NameTextWidget(
                name: arguments[2],
              ),
        const BufferIndicatorWidget(),
        _buildCastingStatusText(),
        // Auto-skip countdown overlay for live TV
        if (_isAutoSkipping && arguments[3] == "live tv")
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.85),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.white, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'Channel unavailable',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontFamily: 'youtubeSansSemiBold',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Playing next channel in $_autoSkipCountdown...',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontFamily: 'youtubeSans',
                      ),
                    ),
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: _cancelAutoSkip,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white54),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontFamily: 'youtubeSansSemiBold',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (videoPlayerViewModel.playbackError.value && !_isAutoSkipping)
          const PlaybackErrorWidget(),
        if (arguments[3] != "live tv")
          DurationSliderWidget(
            type: arguments[3],
          ),
        BottomWidget(
          type: arguments[3],
          havePiPMode: havePiPMode,
          playbackContext: List<dynamic>.from(arguments as List),
          onPipPressed: () async {
            // ✅ YEH LINE ADD KARO
            debugPrint('[VideoPlayer] PiP button pressed');
            await videoPlayerViewModel.enterPipMode();
          },
          onNextEpisodePressed: _playNextEpisode,
        ),
        const VolumeSliderWidget(),
      ],
    );
  }

  Size _calculatePlayerSizeForViewport(
    Size viewportSize,
    double selectedAspectRatio,
  ) {
    final mode = videoPlayerViewModel.getCurrentAspectRatioName();
    if (mode == 'Fit' || mode == 'Fill') {
      return viewportSize;
    }

    final safeAspectRatio = selectedAspectRatio <= 0
        ? videoPlayerViewModel.getEffectiveAspectRatio()
        : selectedAspectRatio;
    final viewportAspectRatio = viewportSize.width / viewportSize.height;

    if (viewportAspectRatio > safeAspectRatio) {
      final height = viewportSize.height;
      final width = height * safeAspectRatio;
      return Size(width.clamp(0.0, viewportSize.width), height);
    }

    final width = viewportSize.width;
    final height = width / safeAspectRatio;
    return Size(width, height.clamp(0.0, viewportSize.height));
  }

  Widget _buildCastingStatusText() {
    final isConnecting = _castService.isConnecting.value;
    final isCasting = _castService.isCasting.value;
    if (videoPlayerViewModel.isInPipMode.value ||
        (!isConnecting && !isCasting)) {
      return const SizedBox.shrink();
    }

    final deviceName = _castService.castingDeviceName.value.trim().isEmpty
        ? 'TV'
        : _castService.castingDeviceName.value.trim();

    return Positioned.fill(
      child: IgnorePointer(
        child: SafeArea(
          child: Align(
            alignment: const Alignment(0, -0.28),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.34),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      isConnecting
                          ? 'Connecting to $deviceName'
                          : 'Connected to $deviceName',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        shadows: [
                          Shadow(color: Colors.black87, blurRadius: 10),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- EPG Overlay Panel ---
  Widget _buildEpgOverlay() {
    final loginViewModel = Get.find<LoginViewModel>();
    final isApiUser =
        loginViewModel.userProfileInformation.value?.loginType == "api";
    final screenWidth = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final topInset = MediaQuery.paddingOf(context).top;

    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: isLandscape ? screenWidth * 0.35 : screenWidth * 0.80,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {}, // absorb taps so video controls don't toggle
        child: Stack(
          children: [
            Container(
              color: const Color(0xFF0D1B2A),
              child: Column(
                children: [
                  _buildEpgPanelHeader(topInset: topInset),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(left: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildOverlayTab('All', 0),
                          const SizedBox(width: 8),
                          _buildOverlayTab('Recent', 1),
                          const SizedBox(width: 8),
                          _buildOverlayTab('Favorites', 2),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_epgTabIndex == 0)
                    _buildCategoryDropdown(
                      loginViewModel: loginViewModel,
                      logPrefix: 'Overlay',
                    ),
                  Container(
                    height: 32,
                    margin:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search,
                            color: Colors.white54, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _epgSearchController,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                            decoration: const InputDecoration(
                              hintText: 'Search...',
                              hintStyle: TextStyle(
                                  color: Colors.white38, fontSize: 12),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 6),
                            ),
                            onChanged: (val) {
                              debugPrint('[VideoPlayer] Overlay search: $val');
                              setState(() => _epgSearchQuery = val);
                            },
                          ),
                        ),
                        if (_epgSearchQuery.isNotEmpty)
                          InkWell(
                            onTap: () {
                              _epgSearchController.clear();
                              setState(() => _epgSearchQuery = '');
                            },
                            child: const Icon(Icons.close,
                                color: Colors.white38, size: 14),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _buildOverlayChannelList(loginViewModel, isApiUser),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Side panel version of the guide (for landscape Row layout — not an overlay)
  Widget _buildEpgSidePanel() {
    final loginViewModel = Get.find<LoginViewModel>();
    final isApiUser =
        loginViewModel.userProfileInformation.value?.loginType == "api";
    final topInset = MediaQuery.paddingOf(context).top;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {}, // absorb taps
      child: Stack(
        children: [
          Container(
            color: const Color(0xFF0D1B2A),
            child: Column(
              children: [
                _buildEpgPanelHeader(topInset: topInset),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildOverlayTab('All', 0),
                        const SizedBox(width: 8),
                        _buildOverlayTab('Recent', 1),
                        const SizedBox(width: 8),
                        _buildOverlayTab('Favorites', 2),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                if (_epgTabIndex == 0)
                  _buildCategoryDropdown(
                    loginViewModel: loginViewModel,
                    logPrefix: 'Side panel',
                  ),
                Container(
                  height: 32,
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Colors.white54, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          controller: _epgSearchController,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                          decoration: const InputDecoration(
                            hintText: 'Search...',
                            hintStyle: TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 6),
                          ),
                          onChanged: (val) {
                            setState(() => _epgSearchQuery = val);
                          },
                        ),
                      ),
                      if (_epgSearchQuery.isNotEmpty)
                        InkWell(
                          onTap: () {
                            _epgSearchController.clear();
                            setState(() => _epgSearchQuery = '');
                          },
                          child: const Icon(
                            Icons.close,
                            color: Colors.white38,
                            size: 14,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isApiUser)
                  Container(
                    height: 32,
                    color: AppColors.primaryColor,
                    child: Row(
                      children: [
                        Container(
                          width: 100,
                          alignment: Alignment.center,
                          child: const Text(
                            'Today',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontFamily: 'youtubeSansSemiBold',
                            ),
                          ),
                        ),
                        ..._epgTimeSlots.map((slot) {
                          final timeStr =
                              '${slot.hour > 12 ? slot.hour - 12 : slot.hour == 0 ? 12 : slot.hour}:${slot.minute.toString().padLeft(2, '0')} ${slot.hour >= 12 ? 'PM' : 'AM'}';
                          return Expanded(
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.3),
                                    width: 0.5,
                                  ),
                                ),
                              ),
                              child: Text(
                                timeStr,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontFamily: 'youtubeSans',
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(width: 30),
                      ],
                    ),
                  ),
                Expanded(
                  child: _buildOverlayChannelList(loginViewModel, isApiUser),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build a tab button for the overlay panel
  Widget _buildEpgPanelHeader({required double topInset}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        left: 8,
        right: 8,
        top: topInset + 8,
        bottom: 6,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Live TV',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontFamily: 'youtubeSansSemiBold',
              ),
            ),
          ),
          Material(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _setEpgOverlayVisible(false),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.close,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlayTab(String label, int index) {
    final isActive = _epgTabIndex == index;
    const tealColor = Color(0xFF1E9CA4);
    return InkWell(
      onTap: () {
        debugPrint('[VideoPlayer] Overlay tab changed: $label ($index)');
        setState(() => _epgTabIndex = index);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? tealColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            fontFamily: 'youtubeSansSemiBold',
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown({
    required LoginViewModel loginViewModel,
    required String logPrefix,
  }) {
    final keys = loginViewModel.liveTvDetailAllData.keys
        .where((k) => k.toLowerCase() != 'all')
        .toList();
    if (keys.isEmpty) {
      return const SizedBox.shrink();
    }

    if (_epgSelectedCategory == null || !keys.contains(_epgSelectedCategory)) {
      _epgSelectedCategory = arguments[4]?.toString() ?? keys.first;
      if (!keys.contains(_epgSelectedCategory)) {
        _epgSelectedCategory = keys.first;
      }
    }

    return Container(
      height: 32,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _epgSelectedCategory,
          isExpanded: true,
          dropdownColor: Colors.black87,
          icon:
              const Icon(Icons.arrow_drop_down, color: Colors.white, size: 18),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontFamily: 'youtubeSansSemiBold',
          ),
          items: keys.map((key) {
            final count = loginViewModel.liveTvDetailAllData[key]?.length ?? 0;
            return DropdownMenuItem<String>(
              value: key,
              child: Text(
                '$count $key',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (val) {
            debugPrint('[VideoPlayer] $logPrefix category: $val');
            setState(() => _epgSelectedCategory = val);
          },
        ),
      ),
    );
  }

  /// Get channels for the current overlay tab/filter
  List<Map<String, dynamic>> _getOverlayChannels(
      LoginViewModel loginViewModel) {
    List<Map<String, dynamic>> result = [];

    switch (_epgTabIndex) {
      case 0: // All
        final cat = _epgSelectedCategory;
        if (cat != null) {
          final channels = loginViewModel.liveTvDetailAllData[cat];
          if (channels != null) {
            for (int i = 0; i < channels.length; i++) {
              result.add({'channel': channels[i], 'category': cat, 'index': i});
            }
          }
        }
        break;
      case 1: // Recent
        final box =
            Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
        final currentUser =
            loginViewModel.userProfileInformation.value?.userName ?? '';
        final userIndex =
            box.values.toList().indexWhere((m) => m.name == currentUser);
        if (userIndex >= 0) {
          final recentList = box.getAt(userIndex)?.recentlyModelData ?? [];
          for (final fav in recentList) {
            final channels = loginViewModel.liveTvDetailAllData[fav.key];
            if (channels != null && fav.index < channels.length) {
              result.add({
                'channel': channels[fav.index],
                'category': fav.key,
                'index': fav.index
              });
            }
          }
        }
        break;
      case 2: // Favorites
        final box = Hive.box<ProfileFavoriteModel>('favoriteLiveTv');
        final profileName =
            loginViewModel.userProfileInformation.value?.name ?? '';
        final profileIndex = box.keys.toList().indexOf(profileName);
        if (profileIndex >= 0) {
          final profileFav = box.values.toList()[profileIndex];
          for (final fav in profileFav.favoriteModelData) {
            final channels = loginViewModel.liveTvDetailAllData[fav.key];
            if (channels != null && fav.index < channels.length) {
              result.add({
                'channel': channels[fav.index],
                'category': fav.key,
                'index': fav.index
              });
            }
          }
        }
        break;
    }

    // Apply search filter
    if (_epgSearchQuery.isNotEmpty) {
      result = result.where((entry) {
        final channel = entry['channel'];
        return channel.name
            .toLowerCase()
            .contains(_epgSearchQuery.toLowerCase());
      }).toList();
    }

    return result;
  }

  Widget _buildOverlayChannelList(
      LoginViewModel loginViewModel, bool isApiUser) {
    if (!loginViewModel.gotLiveTvData.value) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }

    final channels = _getOverlayChannels(loginViewModel);
    if (channels.isEmpty) {
      return const Center(
        child: Text(
          'No channels',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      scrollDirection: Axis.vertical,
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channelEntry = channels[index];
        final isPlaying = arguments[4] == channelEntry['category'] &&
            arguments[5] == channelEntry['index'];
        return _buildEpgChannelItem(
          channelEntry['channel'],
          channelEntry['category'] as String,
          channelEntry['index'] as int,
          isPlaying,
          loginViewModel,
          isApiUser: isApiUser,
        );
      },
    );
  }

  // --- EPG Channel Item ---
  Widget _buildEpgChannelItem(
    dynamic channel,
    String category,
    int index,
    bool isPlaying,
    LoginViewModel loginViewModel, {
    bool isApiUser = true,
  }) {
    return InkWell(
      onTap: () {
        debugPrint(
            '[VideoPlayer] EPG channel tapped: ${channel.name} category=$category index=$index');
        final videoUrl = loginViewModel.buildStreamUrl(
          streamId: channel.streamId,
          m3uPlayUrl: channel.m3uPlayUrl,
          streamType: "live tv",
        );

        // ✅ Track channel change
        firebaseEventViewModel.trackChannelChange(
          channelName: channel.name,
          category: category,
          channelId: channel.streamId.toString(),
        );

        debugPrint('[VideoPlayer] Switching to URL: $videoUrl');
        videoPlayerViewModel.updateCurrentMedia(
          title: channel.name,
          thumbnail: channel.logo?.toString() ?? arguments[1],
          currentUrl: videoUrl,
          keyValue: category,
          index: index,
        );

        if (Platform.isIOS) {
          _currentVideoUrl = videoUrl;
          videoPlayerViewModel.lastUrlForIos = videoUrl;
          _iosPlayerKey?.currentState?.changeMedia(videoUrl);
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            videoPlayerViewModel.checkResumeVideo(
              videoPath: videoUrl,
              name: channel.name,
              httpReferrer: channel.httpReferrer,
              httpUserAgent: channel.httpUserAgent,
            );
          });
        }

        videoPlayerViewModel.videoPlayerClosed.value = false;
        setState(() {
          arguments[0] = videoUrl;
          arguments[4] = category;
          arguments[5] = index;
          arguments[2] = channel.name;
          // Keep overlay open so user can keep switching channels
        });
      },
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: isPlaying
              ? AppColors.primaryColor.withOpacity(0.15)
              : Colors.transparent,
          border: Border(
            bottom:
                BorderSide(color: Colors.white.withOpacity(0.1), width: 0.5),
          ),
        ),
        child: Row(
          children: [
            // Channel logo + name
            const SizedBox(width: 6),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
              padding: const EdgeInsets.all(2),
              child: ImageCustomWidget(
                url: channel.logo,
                errorIcon: 'live_tv_icon',
                boxFit: BoxFit.contain,
                type: 'Live Tv',
              ),
            ),
            const SizedBox(width: 4),
            // For API users, keep fixed width; for M3U users, expand to fill space
            isApiUser
                ? SizedBox(
                    width: 60,
                    child: _buildChannelNameColumn(channel, isPlaying),
                  )
                : Expanded(
                    child: _buildChannelNameColumn(channel, isPlaying),
                  ),
            // EPG time slots (only show for API users)
            if (isApiUser)
              ..._epgTimeSlots.map((slot) {
                final epgTitle = _getEpgForTime(channel, slot, loginViewModel);
                return Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                            color: Colors.white.withValues(alpha: 0.1),
                            width: 0.5),
                      ),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      epgTitle.isEmpty ? 'No EPG data available' : epgTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: epgTitle.isEmpty
                            ? Colors.white.withValues(alpha: 0.4)
                            : Colors.white,
                        fontSize: 8,
                        fontFamily: 'youtubeSans',
                      ),
                    ),
                  ),
                );
              }),
            // Favorite heart
            SizedBox(
              width: 30,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  _isChannelFavorite(category, index)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  color: _isChannelFavorite(category, index)
                      ? AppColors.primaryColor
                      : Colors.white.withValues(alpha: 0.4),
                  size: 14,
                ),
                onPressed: () {
                  final favoriteViewModel = Get.find<FavoriteViewModel>();
                  final isFav = _isChannelFavorite(category, index);
                  // ✅ Track favorite event
                  firebaseEventViewModel.trackFavorite(
                    contentType: 'live_tv',
                    contentName: channel.name,
                    action: isFav ? 'remove' : 'add',
                  );
                  favoriteViewModel.addOrRemoveFromFavorites(
                    key: category,
                    index: index,
                    name: channel.name,
                    type: 'live tv',
                    dataType: 'favoriteLiveTv',
                    context: context,
                    action: isFav ? "Remove" : "Add",
                  );
                  setState(() {});
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Channel Name Column Helper ---
  Widget _buildChannelNameColumn(dynamic channel, bool isPlaying) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          channel.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontFamily: 'youtubeSansSemiBold',
          ),
        ),
        if (isPlaying) const SizedBox(height: 4),
        if (isPlaying)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/icons/live-streaming.png',
                width: 8,
                height: 8,
                color: AppColors.primaryColor,
              ),
              const SizedBox(width: 2),
              const Flexible(
                child: Text(
                  'WATCHING',
                  style: TextStyle(
                    color: AppColors.primaryColor,
                    fontSize: 7,
                    fontFamily: 'youtubeSansSemiBold',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    );
  }

  // --- Check if a channel is in favorites ---
  bool _isChannelFavorite(String category, int index) {
    final loginViewModel = Get.find<LoginViewModel>();
    final box = Hive.box<ProfileFavoriteModel>('favoriteLiveTv');
    final profileName = loginViewModel.userProfileInformation.value?.name ?? '';
    final profileIndex = box.keys.toList().indexOf(profileName);
    if (profileIndex < 0) return false;
    final profileFav = box.values.toList()[profileIndex];
    return profileFav.favoriteModelData
        .any((f) => f.key == category && f.index == index);
  }

  // --- EPG Program Text ---
  Widget _buildEpgProgramText(
      dynamic channel, LoginViewModel loginViewModel, bool isPlaying) {
    // M3U users have no EPG data — only show the "NOW PLAYING" badge, no subtitle
    final isM3u =
        loginViewModel.userProfileInformation.value?.loginType != "api";
    if (isM3u) {
      if (!isPlaying) return const SizedBox.shrink();
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/icons/live-streaming.png',
            width: 10,
            height: 10,
            color: AppColors.primaryColor,
          ),
          const SizedBox(width: 4),
          const Text(
            'NOW PLAYING',
            style: TextStyle(
              color: AppColors.primaryColor,
              fontSize: 9,
              fontFamily: 'youtubeSansSemiBold',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }

    final now = DateTime.now();
    final epgTitle = _getEpgForTime(channel, now, loginViewModel);

    if (epgTitle.isEmpty) {
      if (isPlaying) {
        return Row(
          children: [
            Image.asset(
              'assets/icons/live-streaming.png',
              width: 10,
              height: 10,
              color: AppColors.primaryColor,
            ),
            const SizedBox(width: 3),
            const Text(
              'WATCHING',
              style: TextStyle(
                color: AppColors.primaryColor,
                fontSize: 9,
                fontFamily: 'youtubeSansSemiBold',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );
      }
      return const Text(
        'No EPG data',
        style: TextStyle(
          color: Colors.white54,
          fontSize: 9,
          fontFamily: 'youtubeSans',
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    return Row(
      children: [
        if (isPlaying) ...[
          Image.asset(
            'assets/icons/live-streaming.png',
            width: 10,
            height: 10,
            color: AppColors.primaryColor,
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            epgTitle,
            style: TextStyle(
              color: isPlaying ? AppColors.primaryColor : Colors.white70,
              fontSize: 9,
              fontFamily: 'youtubeSans',
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // --- Get EPG for current time ---
  String _getEpgForTime(
      dynamic channel, DateTime currentTime, LoginViewModel loginViewModel) {
    final epgChannelId = channel.epgChannelId;
    if (epgChannelId == null || epgChannelId.isEmpty) return '';
    if (!loginViewModel.epgData.containsKey(epgChannelId)) return '';

    final data = loginViewModel.epgData[epgChannelId];
    if (data is! Map || !data.containsKey('programmes')) return '';

    final programs = data['programmes'];
    if (programs is! List) return '';

    for (final program in programs) {
      try {
        final startStr = program['start']?.toString();
        final stopStr = program['stop']?.toString();
        if (startStr == null || stopStr == null) continue;
        if (startStr.length < 14 || stopStr.length < 14) continue;

        final pStart = DateTime.parse(
          '${startStr.substring(0, 4)}-${startStr.substring(4, 6)}-${startStr.substring(6, 8)}T${startStr.substring(8, 10)}:${startStr.substring(10, 12)}:${startStr.substring(12, 14)}',
        );
        final pStop = DateTime.parse(
          '${stopStr.substring(0, 4)}-${stopStr.substring(4, 6)}-${stopStr.substring(6, 8)}T${stopStr.substring(8, 10)}:${stopStr.substring(10, 12)}:${stopStr.substring(12, 14)}',
        );

        if (currentTime.isAfter(pStart) && currentTime.isBefore(pStop)) {
          return program['title']?.toString() ?? '';
        }
      } catch (e) {
        debugPrint('[VideoPlayer] EPG parse error: $e');
      }
    }
    return '';
  }

  /// Build iOS video player using media_kit
  Widget _buildIosPlayer() {
    // Get fallback URLs from arguments if available
    List<String> videoUrls = [_currentVideoUrl!];
    if (arguments.length > 6 && arguments[6] is List<String>) {
      videoUrls = arguments[6] as List<String>;
    }

    return IosVideoPlayerWidget(
      key: _iosPlayerKey,
      videoUrls: videoUrls,
      httpReferrer: _httpReferrer,
      httpUserAgent: _httpUserAgent,
      isLiveStream: videoPlayerViewModel.isLiveStream.value,
      resumePosition: videoPlayerViewModel.sliderValue.value > 0
          ? videoPlayerViewModel.sliderValue.value
          : null,
      onInitialized: () {
        debugPrint('[VideoPlayerView] iOS player initialized');
        videoPlayerViewModel.isBuffering.value = false;
        videoPlayerViewModel.playbackError.value = false;

        // ✅ NEW: Load subtitles after player initialized
        videoPlayerViewModel.loadSubtitles(_currentVideoUrl!);
      },
      onSubtitleTracksChanged: (tracks) {
        videoPlayerViewModel.updateIosEmbeddedSubtitleTracks(tracks);
      },
      onPlay: () {
        videoPlayerViewModel.isPlaying.value = true;
        videoPlayerViewModel.isBuffering.value = false;
      },
      onPause: () {
        videoPlayerViewModel.isPlaying.value = false;
      },
      onBufferingStart: () {
        videoPlayerViewModel.isBuffering.value = true;
      },
      onBufferingEnd: () {
        videoPlayerViewModel.isBuffering.value = false;
      },
      onProgress: (position, duration) {
        videoPlayerViewModel.sliderValue.value = position.inSeconds.toDouble();
        videoPlayerViewModel.movieOrSeriesDuration.value =
            duration.inSeconds.toDouble();

        // Set formatted position/duration strings for the controls UI
        if (duration.inHours == 0) {
          final strPos = position.toString().split('.').first;
          final strDur = duration.toString().split('.').first;
          videoPlayerViewModel.position.value =
              "${strPos.split(':')[1]}:${strPos.split(':')[2]}";
          videoPlayerViewModel.duration.value =
              "${strDur.split(':')[1]}:${strDur.split(':')[2]}";
        } else {
          videoPlayerViewModel.position.value =
              position.toString().split('.').first;
          videoPlayerViewModel.duration.value =
              duration.toString().split('.').first;
        }
        videoPlayerViewModel.validPosition.value =
            duration.compareTo(position) >= 0;
      },
      onError: (error) {
        debugPrint('[VideoPlayerView] iOS player error: $error');
        videoPlayerViewModel.playbackError.value = true;
      },
      onFinished: () {
        debugPrint('[VideoPlayerView] iOS playback finished');
      },
    );
  }
}
