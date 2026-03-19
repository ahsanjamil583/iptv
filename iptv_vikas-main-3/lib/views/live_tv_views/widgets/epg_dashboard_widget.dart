import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:native_device_orientation/native_device_orientation.dart';

import '../../../app_constant.dart';
import '../../../components/image_custom_widget.dart';
import '../../../models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import '../../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../models/recently_watched_model.dart';
import '../../../src/colors/colors.dart';
import '../../../routes/app_pages.dart';
import '../../../services/cast_service.dart';
import '../../../view_models/dashboard_view_model.dart';
import '../../../view_models/favorite_view_model.dart';
import '../../../view_models/login_view_model.dart';
import '../../video_player_views/widgets/native_air_play_button.dart';
import '../../../view_models/video_player_view_model.dart';
import 'package:fl_pip/fl_pip.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:screen_brightness/screen_brightness.dart';

/// EPG Dashboard Widget for Xtream Code users
/// Portrait-only EPG view with mini player; rotate opens full VideoPlayerView
class EpgDashboardWidget extends StatefulWidget {
  const EpgDashboardWidget({super.key});

  @override
  State<EpgDashboardWidget> createState() => _EpgDashboardWidgetState();
}

/// No-op controls overlay for media_kit Video widget (iOS mini player)
Widget NoVideoControls(VideoState state) => const SizedBox.shrink();

class _EpgDashboardWidgetState extends State<EpgDashboardWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final DashboardViewModel dashboardViewModel = Get.find();
  final LoginViewModel loginViewModel = Get.find();
  final FavoriteViewModel favoriteViewModel = Get.find();
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  // final VideoPlayerViewModel videoPlayerViewModel = Get.find();

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _channelScrollController = ScrollController();

  String? selectedCategory;
  String _searchQuery = '';

  // Player state (Android - BetterPlayer)
  BetterPlayerController? _playerController;
  // Player state (iOS - media_kit)
  Player? _iosPlayer;
  VideoController? _iosVideoController;
  bool _iosPlayerReady = false;

  String? _currentPlayingName;
  String? _currentPlayingKey;
  int? _currentPlayingIndex;
  bool _isPlayerLoading = false;

  // Auto-skip countdown when channel is unavailable
  Timer? _autoSkipTimer;
  int _autoSkipCountdown = 0;
  bool _isAutoSkipping = false;

  // Grid vs Player+Guide mode
  bool _showGridView = true;

  // Mini player controls
  bool _showMiniPlayerControls = false;
  bool _isPlaying = true;
  Timer? _hideControlsTimer;
  double _volumeValue = 0.5;
  double _brightnessValue = 0.5;

  // EPG time slots
  late List<DateTime> _timeSlots;
  bool _isOpeningFullscreenFromRotation = false;
  StreamSubscription<NativeDeviceOrientation>? _deviceOrientationSubscription;
  Orientation? _lastAppliedDashboardOrientation;

  Future<void> _enableMiniPlayerAutoRotation() async {
    await videoPlayerViewModel.applyPlayerAutoRotationPolicy();
  }

  Future<void> _restoreDashboardOrientation() async {
    await videoPlayerViewModel.applyAppOrientationPolicy();
  }

  Future<void> _closeLandscapeDashboard() async {
    if (_currentPlayingName != null) {
      _disposePlayer();
    }

    await _restoreDashboardOrientation();

    if (!mounted) {
      return;
    }

    setState(() {
      _showGridView = true;
      _currentPlayingName = null;
      _currentPlayingKey = null;
      _currentPlayingIndex = null;
      _isPlayerLoading = false;
    });
  }

  bool _isLandscapeLayout(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    debugPrint('[EPG Dashboard] initState');
    _tabController = TabController(length: 3, vsync: this);

    // Initialize with first category
    if (loginViewModel.liveTvDetailAllData.isNotEmpty) {
      final keys = loginViewModel.liveTvDetailAllData.keys
          .where((k) => k.toLowerCase() != 'all')
          .toList();
      if (keys.isNotEmpty) {
        selectedCategory = keys.first;
      }
    }

    // Generate 4 time slots at 30-min intervals from current time
    _generateTimeSlots();

    // Initialize volume and brightness from phone settings
    _initVolumeAndBrightness();
    _startDeviceOrientationListener();
  }

  void _startDeviceOrientationListener() {
    _deviceOrientationSubscription?.cancel();
    _deviceOrientationSubscription = NativeDeviceOrientationCommunicator()
        .onOrientationChanged(useSensor: true)
        .listen((deviceOrientation) {
      if (!mounted || _showGridView || _currentPlayingName == null) {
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

      if (orientation == null ||
          orientation == _lastAppliedDashboardOrientation) {
        return;
      }

      if (orientation == Orientation.landscape &&
          !_isOpeningFullscreenFromRotation) {
        _isOpeningFullscreenFromRotation = true;
        _openFullscreenPlayer(fromRotation: true);
        return;
      }

      unawaited(_applyDashboardDeviceOrientation(orientation));
    });
  }

  Future<void> _applyDashboardDeviceOrientation(Orientation orientation) async {
    _lastAppliedDashboardOrientation = orientation;
    await SystemChrome.setPreferredOrientations(
      orientation == Orientation.landscape
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [
              DeviceOrientation.portraitUp,
              DeviceOrientation.portraitDown,
            ],
    );

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initVolumeAndBrightness() async {
    // Get current volume and add listener for hardware button changes
    VolumeController.instance.showSystemUI = false;
    final volume = await VolumeController.instance.getVolume();

    // Listen for volume changes from hardware buttons
    VolumeController.instance.addListener((vol) {
      if (mounted) {
        setState(() => _volumeValue = vol);
      }
    });

    // Get current brightness
    final brightness = await ScreenBrightness().system;

    // Listen for brightness changes
    ScreenBrightness().onSystemScreenBrightnessChanged.listen((br) {
      if (mounted) {
        setState(() => _brightnessValue = br);
      }
    });

    if (mounted) {
      setState(() {
        _volumeValue = volume;
        _brightnessValue = brightness;
      });
    }
  }

  void _generateTimeSlots() {
    final now = DateTime.now();
    final minutes = now.minute < 30 ? 0 : 30;
    final base = DateTime(now.year, now.month, now.day, now.hour, minutes);
    _timeSlots = List.generate(4, (i) => base.add(Duration(minutes: i * 30)));
  }

  @override
  void dispose() {
    debugPrint('[EPG Dashboard] dispose');
    WidgetsBinding.instance.removeObserver(this);
    _deviceOrientationSubscription?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    _channelScrollController.dispose();
    _autoSkipTimer?.cancel();
    _hideControlsTimer?.cancel();
    VolumeController.instance.removeListener(); // Clean up volume listener
    _disposePlayer();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  void _disposePlayer() {
    // Android
    final controller = _playerController;
    _playerController = null;
    if (controller != null) {
      debugPrint('[EPG Dashboard] Disposing BetterPlayer controller');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          controller.dispose();
        } catch (e) {
          debugPrint('[EPG Dashboard] Error disposing BetterPlayer: $e');
        }
      });
    }

    // iOS
    _iosPlayer?.stop();
    _iosPlayer?.dispose();
    _iosPlayer = null;
    _iosVideoController = null;
    _iosPlayerReady = false;
  }

  // --- Mini Player Controls ---

  void _toggleMiniPlayerControls() {
    setState(() {
      _showMiniPlayerControls = !_showMiniPlayerControls;
    });
    if (_showMiniPlayerControls) {
      _startHideControlsTimer();
    } else {
      _hideControlsTimer?.cancel();
    }
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _showMiniPlayerControls = false);
      }
    });
  }

  void _togglePlayPause() {
    if (CastService.to.isCasting.value) {
      final remoteState = CastService.to.remotePlayerState.value;
      final shouldPauseRemote =
          remoteState == 'PLAYING' || remoteState == 'BUFFERING';

      if (_playerController != null && _isPlaying) {
        _playerController!.pause();
      } else if (_iosPlayer != null && _isPlaying) {
        _iosPlayer!.pause();
      }

      if (shouldPauseRemote) {
        CastService.to.pause();
      } else {
        CastService.to.play();
      }

      setState(() => _isPlaying = !shouldPauseRemote);
      _startHideControlsTimer();
      return;
    }

    if (_playerController != null) {
      if (_isPlaying) {
        _playerController!.pause();
      } else {
        _playerController!.play();
      }
    } else if (_iosPlayer != null) {
      if (_isPlaying) {
        _iosPlayer!.pause();
      } else {
        _iosPlayer!.play();
      }
    }
    setState(() => _isPlaying = !_isPlaying);
    _startHideControlsTimer();
  }

  // --- Player Logic ---

  Future<void> _playChannel(
      LiveTvDetailDataModel channel, String key, int index) async {
    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: channel.streamId,
      m3uPlayUrl: channel.m3uPlayUrl,
      streamType: "live tv",
    );

    videoPlayerViewModel.setCurrentCastMedia(
      url: videoUrl,
      title: channel.name,
      thumbnail: channel.logo ?? '',
      referrer: channel.httpReferrer,
      userAgent: channel.httpUserAgent,
    );

    videoPlayerViewModel.configurePlayerContext(
      type: 'live tv',
      title: channel.name,
      thumbnail: channel.logo ?? '',
      currentUrl: videoUrl,
    );

    debugPrint(
        '[EPG Dashboard] Playing channel: ${channel.name} url=$videoUrl');

    // Save to recently watched
    _saveToRecentlyWatched(key, index);
    await _enableMiniPlayerAutoRotation();

    setState(() {
      _currentPlayingName = channel.name;
      _currentPlayingKey = key;
      _currentPlayingIndex = index;
      _isPlayerLoading = true;
      _showGridView = false;
      _lastAppliedDashboardOrientation = null;
      _isPlaying = true; // Reset playing state for new channel
      _showMiniPlayerControls = false;
      // Cancel any running auto-skip countdown
      _autoSkipTimer?.cancel();
      _autoSkipCountdown = 0;
      _isAutoSkipping = false;
    });

    // Dispose old controller safely
    final oldController = _playerController;
    _playerController = null;
    if (oldController != null) {
      debugPrint('[EPG Dashboard] Disposing old player controller');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldController.dispose();
      });
    }

    if (Platform.isAndroid) {
      try {
        _playerController = BetterPlayerController(
          BetterPlayerConfiguration(
            autoPlay: true,
            fit: BoxFit.contain,
            aspectRatio: 16 / 9,
            handleLifecycle: true,
            autoDispose: false,
            controlsConfiguration: BetterPlayerControlsConfiguration(
              showControls: false,
              enablePlayPause: true,
              enableMute: true,
              enableProgressBar: false,
              enableSkips: false,
              enableFullscreen: false,
              enableSubtitles: false,
              enableQualities: false,
              enablePlaybackSpeed: false,
              enableAudioTracks: false,
              controlBarColor: Colors.black54,
              iconsColor: Colors.white,
            ),
          ),
          betterPlayerDataSource: BetterPlayerDataSource(
            BetterPlayerDataSourceType.network,
            videoUrl,
            liveStream: true,
            headers: {
              if (channel.httpReferrer != null &&
                  channel.httpReferrer!.isNotEmpty)
                'Referer': channel.httpReferrer!,
              if (channel.httpUserAgent != null &&
                  channel.httpUserAgent!.isNotEmpty)
                'User-Agent': channel.httpUserAgent!,
            },
          ),
        );
        debugPrint('[EPG Dashboard] BetterPlayer controller created');

        _playerController!.addEventsListener((event) {
          debugPrint(
              '[EPG Dashboard] Player event: ${event.betterPlayerEventType}');
          if (event.betterPlayerEventType ==
                  BetterPlayerEventType.initialized ||
              event.betterPlayerEventType == BetterPlayerEventType.play) {
            unawaited(_enableMiniPlayerAutoRotation());
            if (mounted) {
              setState(() {
                _isPlayerLoading = false;
                // Channel is working — cancel any countdown
                _autoSkipTimer?.cancel();
                _autoSkipCountdown = 0;
                _isAutoSkipping = false;
              });
            }
          }
          if (event.betterPlayerEventType == BetterPlayerEventType.exception) {
            debugPrint('[EPG Dashboard] Player exception — starting auto-skip');
            if (mounted) {
              setState(() => _isPlayerLoading = false);
              _startAutoSkipCountdown();
            }
          }
        });

        // Fallback: if still loading after 20 seconds, channel is likely unavailable
        Future.delayed(const Duration(seconds: 20), () {
          if (mounted && _isPlayerLoading) {
            debugPrint('[EPG Dashboard] Loading timeout — starting auto-skip');
            setState(() => _isPlayerLoading = false);
            _startAutoSkipCountdown();
          }
        });
      } catch (e) {
        debugPrint('[EPG Dashboard] Error initializing player: $e');
        if (mounted) {
          setState(() => _isPlayerLoading = false);
          _startAutoSkipCountdown();
        }
      }
    } else {
      // iOS — use media_kit inline mini player
      debugPrint('[EPG Dashboard] iOS: initialising media_kit mini player');
      try {
        _iosPlayer = Player(
          configuration: const PlayerConfiguration(
            bufferSize: 16 * 1024 * 1024,
          ),
        );
        _iosVideoController = VideoController(_iosPlayer!);

        // Configure for live stream
        final platform = _iosPlayer!.platform;
        if (platform is NativePlayer) {
          await platform.setProperty('cache', 'yes');
          await platform.setProperty('stream-lavf-o',
              'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5');
        }

        final headers = <String, String>{
          if (channel.httpUserAgent != null &&
              channel.httpUserAgent!.isNotEmpty)
            'User-Agent': channel.httpUserAgent!,
          if (channel.httpReferrer != null && channel.httpReferrer!.isNotEmpty)
            'Referer': channel.httpReferrer!,
        };

        await _iosPlayer!.open(
          Media(videoUrl, httpHeaders: headers),
          play: true,
        );

        // Listen for first play event to clear loading
        _iosPlayer!.stream.playing.listen((playing) {
          if (playing && mounted) {
            setState(() {
              _iosPlayerReady = true;
              _isPlayerLoading = false;
            });
          }
        });

        // Fallback: clear loading after 4s
        Future.delayed(const Duration(seconds: 4), () {
          if (mounted && _isPlayerLoading) {
            setState(() {
              _iosPlayerReady = true;
              _isPlayerLoading = false;
            });
          }
        });

        if (mounted) setState(() {});
      } catch (e) {
        debugPrint('[EPG Dashboard] iOS player error: $e');
        if (mounted) setState(() => _isPlayerLoading = false);
      }
    }
  }

  // --- Auto-skip to next channel ---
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
    final channels = _getChannelsForTab();
    if (channels.isEmpty || _currentPlayingIndex == null) {
      setState(() => _isAutoSkipping = false);
      return;
    }
    // Move to next channel (wrap around)
    final nextIndex = (_currentPlayingIndex! + 1) % channels.length;
    final nextChannel = channels[nextIndex];
    debugPrint(
        '[EPG Dashboard] Auto-skipping to next channel: ${nextChannel.name} (index $nextIndex)');
    setState(() => _isAutoSkipping = false);
    _playChannel(nextChannel, selectedCategory ?? '', nextIndex);
  }

  /// Opens the full-screen VideoPlayerView with all controls
  /// (PiP, aspect ratio, volume, brightness, etc.)
  void _openFullscreenPlayer({bool fromRotation = false}) {
    if (!fromRotation) {
      _isOpeningFullscreenFromRotation = false;
    }
    if (_currentPlayingKey == null || _currentPlayingIndex == null) {
      debugPrint('[EPG Dashboard] No channel selected for fullscreen');
      _isOpeningFullscreenFromRotation = false;
      return;
    }

    final channels = loginViewModel.liveTvDetailAllData[_currentPlayingKey];
    if (channels == null || _currentPlayingIndex! >= channels.length) {
      debugPrint('[EPG Dashboard] Channel data not found');
      _isOpeningFullscreenFromRotation = false;
      return;
    }

    final channel = channels[_currentPlayingIndex!];
    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: channel.streamId,
      m3uPlayUrl: channel.m3uPlayUrl,
      streamType: "live tv",
    );

    debugPrint(
        '[EPG Dashboard] Opening fullscreen player for: ${channel.name}');
    debugPrint('[EPG Dashboard] URL: $videoUrl');

    // Dispose mini player before navigating
    _disposePlayer();
    setState(() {
      _isPlayerLoading = false;
    });

    // Force landscape so the player opens in landscape immediately
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Defer navigation to next frame to avoid GetX error
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(Routes.videoPlayerView, arguments: [
        videoUrl,
        channel.logo.toString(),
        channel.name,
        "live tv",
        _currentPlayingKey,
        _currentPlayingIndex,
        channel.httpReferrer,
        channel.httpUserAgent,
      ])?.whenComplete(() {
        _isOpeningFullscreenFromRotation = false;
      });
    });
  }

  // --- Data helpers ---

  List<LiveTvDetailDataModel> _getChannelsForTab() {
    if (selectedCategory == null) return [];
    final channels = loginViewModel.liveTvDetailAllData[selectedCategory];
    if (channels == null) return [];

    if (_searchQuery.isEmpty) return channels;
    return channels
        .where((c) => c.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  void _saveToRecentlyWatched(String keyValue, int index) {
    if (loginViewModel.userProfileInformation.value == null) return;
    final channels = loginViewModel.liveTvDetailAllData[keyValue];
    if (channels == null || index >= channels.length) return;
    final box =
        Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
    final liveTv = channels[index];
    final currentUser = loginViewModel.userProfileInformation.value!.userName;

    final newFavorite = FavoriteModel(
      key: keyValue,
      index: index,
      type: "livetv",
      name: liveTv.name,
    );

    int userIndex =
        box.values.toList().indexWhere((model) => model.name == currentUser);
    if (userIndex >= 0) {
      RecentlyWatchedModel existingModel = box.getAt(userIndex)!;
      final updatedList =
          List<FavoriteModel>.from(existingModel.recentlyModelData)
            ..removeWhere((m) => m.name == liveTv.name)
            ..insert(0, newFavorite);
      if (updatedList.length > 20)
        updatedList.removeRange(20, updatedList.length);
      box.putAt(
          userIndex,
          RecentlyWatchedModel(
              name: currentUser, recentlyModelData: updatedList));
    } else {
      box.add(RecentlyWatchedModel(
          name: currentUser, recentlyModelData: [newFavorite]));
    }
  }

  String _getEpgForSlot(LiveTvDetailDataModel channel, DateTime slotStart) {
    final slotEnd = slotStart.add(const Duration(minutes: 30));
    final epgChannelId = channel.epgChannelId;

    if (epgChannelId.isEmpty) return '';
    if (!loginViewModel.epgData.containsKey(epgChannelId)) return '';

    final data = loginViewModel.epgData[epgChannelId];

    if (data is Map && data.containsKey('programmes')) {
      final programs = data['programmes'];
      if (programs is List) {
        for (final program in programs) {
          try {
            final startStr = program['start']?.toString();
            final stopStr = program['stop']?.toString();
            if (startStr == null || stopStr == null) continue;

            DateTime pStart, pStop;
            if (startStr.length >= 14) {
              pStart = DateTime.parse(
                  '${startStr.substring(0, 4)}-${startStr.substring(4, 6)}-${startStr.substring(6, 8)}T${startStr.substring(8, 10)}:${startStr.substring(10, 12)}:${startStr.substring(12, 14)}');
            } else {
              continue;
            }
            if (stopStr.length >= 14) {
              pStop = DateTime.parse(
                  '${stopStr.substring(0, 4)}-${stopStr.substring(4, 6)}-${stopStr.substring(6, 8)}T${stopStr.substring(8, 10)}:${stopStr.substring(10, 12)}:${stopStr.substring(12, 14)}');
            } else {
              continue;
            }

            if (pStart.isBefore(slotEnd) && pStop.isAfter(slotStart)) {
              return program['title']?.toString() ?? '';
            }
          } catch (_) {}
        }
      }
    }
    return '';
  }

  // --- BUILD ---

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        if (_showGridView) {
          return _buildGridLayout();
        }
        return _buildPortraitLayout();
      },
    );
  }

  /// Grid view of channels grouped by category (initial screen)
  Widget _buildGridLayout() {
    final isLandscape =
        MediaQuery.of(context).size.width > MediaQuery.of(context).size.height;

    return Column(
      children: [
        if (isLandscape) _buildLandscapeMenuHeader(),
        // Tabs
        _buildTabBar(),
        // Category + search
        _buildCategoryAndSearch(showCategorySelector: false),
        // Channel grid
        Expanded(
          child: Obx(() {
            if (!loginViewModel.gotLiveTvData.value) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryColor),
              );
            }
            return TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildCategorizedHomeSections(),
                _buildGridForChannels(_getRecentChannels()),
                _buildGridForChannels(_getFavoriteChannels()),
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _buildGridForChannels(List<LiveTvDetailDataModel> channels) {
    if (channels.isEmpty) {
      return _emptyWidget('No channels found');
    }
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.85,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        // Find the category key for this channel
        String channelKey = selectedCategory ?? '';
        return _buildGridCard(channel, channelKey, index);
      },
    );
  }

  Widget _buildGridCard(LiveTvDetailDataModel channel, String key, int index) {
    return InkWell(
      onTap: () => _playChannel(channel, key, index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.darkGreyColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.greyColor.withValues(alpha: 0.2),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: ImageCustomWidget(
                  url: channel.logo,
                  errorIcon: 'live_tv_icon',
                  boxFit: BoxFit.contain,
                  type: 'Live Tv',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Text(
                channel.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.whiteColor,
                  fontSize: 11,
                  fontFamily: 'youtubeSansSemiBold',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _getCategoryKeys() {
    return loginViewModel.liveTvDetailAllData.keys
        .where((k) => k.toLowerCase() != 'all')
        .toList();
  }

  Widget _buildCategorizedHomeSections() {
    final filteredKeys = _getCategoryKeys().where((key) {
      final channels = loginViewModel.liveTvDetailAllData[key] ?? [];
      if (_searchQuery.isEmpty) {
        return channels.isNotEmpty;
      }
      return channels.any(
        (channel) =>
            channel.name.toLowerCase().contains(_searchQuery.toLowerCase()),
      );
    }).toList();

    if (filteredKeys.isEmpty) {
      return _emptyWidget('No channels found');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 12),
      itemCount: filteredKeys.length,
      separatorBuilder: (_, __) => const SizedBox(height: 18),
      itemBuilder: (context, index) {
        final categoryKey = filteredKeys[index];
        final channels = (loginViewModel.liveTvDetailAllData[categoryKey] ?? [])
            .where(
              (channel) =>
                  _searchQuery.isEmpty ||
                  channel.name
                      .toLowerCase()
                      .contains(_searchQuery.toLowerCase()),
            )
            .toList();

        return _buildCategorySection(
          title: categoryKey,
          channels: channels,
          categoryKey: categoryKey,
        );
      },
    );
  }

  Widget _buildCategorySection({
    required String title,
    required List<LiveTvDetailDataModel> channels,
    required String categoryKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.whiteColor,
              fontSize: 18,
              fontFamily: 'youtubeSansSemiBold',
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 188,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            scrollDirection: Axis.horizontal,
            itemCount: channels.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return SizedBox(
                width: 132,
                child: _buildGridCard(channels[index], categoryKey, index),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Helper to get recent channels for grid
  List<LiveTvDetailDataModel> _getRecentChannels() {
    final box =
        Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
    final currentUser =
        loginViewModel.userProfileInformation.value?.userName ?? '';
    final userIndex =
        box.values.toList().indexWhere((m) => m.name == currentUser);
    if (userIndex < 0) return [];
    final recentList = box.getAt(userIndex)?.recentlyModelData ?? [];
    final List<LiveTvDetailDataModel> result = [];
    for (final fav in recentList) {
      final channels = loginViewModel.liveTvDetailAllData[fav.key];
      if (channels != null && fav.index < channels.length) {
        result.add(channels[fav.index]);
      }
    }
    return result;
  }

  /// Helper to get favorite channels for grid
  List<LiveTvDetailDataModel> _getFavoriteChannels() {
    final box = Hive.box<ProfileFavoriteModel>('favoriteLiveTv');
    final profileName = loginViewModel.userProfileInformation.value?.name ?? '';
    final profileIndex = box.keys.toList().indexOf(profileName);
    if (profileIndex < 0) return [];
    final profileFav = box.values.toList()[profileIndex];
    final List<LiveTvDetailDataModel> result = [];
    for (final fav in profileFav.favoriteModelData) {
      final channels = loginViewModel.liveTvDetailAllData[fav.key];
      if (channels != null && fav.index < channels.length) {
        result.add(channels[fav.index]);
      }
    }
    return result;
  }

  Widget _buildPortraitLayout() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactLandscape = constraints.maxWidth > constraints.maxHeight;

        if (isCompactLandscape) {
          return _buildLandscapeLayout();
        }

        return Column(
          children: [
            // Player with back-to-grid button
            Stack(
              children: [
                _buildPlayer(
                  videoAspectRatio: isCompactLandscape ? 2.7 : (16 / 9),
                ),
                // Back arrow to return to grid
                Positioned(
                  top: 4,
                  left: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 20),
                    onPressed: () {
                      _disposePlayer();
                      _restoreDashboardOrientation();
                      setState(() {
                        _showGridView = true;
                        _currentPlayingName = null;
                        _currentPlayingKey = null;
                        _currentPlayingIndex = null;
                      });
                    },
                    tooltip: 'Back to channels',
                  ),
                ),
              ],
            ),
            _buildTabBar(),
            _buildCategoryAndSearch(),
            _buildTimeHeader(),
            Expanded(
              child: Obx(() {
                if (!loginViewModel.gotLiveTvData.value) {
                  return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryColor),
                  );
                }
                return TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildAllChannelsList(),
                    _buildRecentChannelsList(),
                    _buildFavoriteChannelsList(),
                  ],
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLandscapeMenuHeader() {
    return Container(
      color: AppColors.backgroundColor,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Live TV',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontFamily: 'youtubeSansBold',
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              unawaited(_closeLandscapeDashboard());
            },
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeLayout() {
    final screenWidth = MediaQuery.of(context).size.width;
    final sidePanelWidth = (screenWidth * 0.34).clamp(320.0, 420.0).toDouble();

    return Row(
      children: [
        SizedBox(
          width: sidePanelWidth,
          child: Container(
            color: AppColors.backgroundColor,
            child: Column(
              children: [
                _buildLandscapeMenuHeader(),
                _buildTabBar(),
                _buildCategoryAndSearch(),
                _buildTimeHeader(),
                Expanded(
                  child: Obx(() {
                    if (!loginViewModel.gotLiveTvData.value) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryColor,
                        ),
                      );
                    }
                    return TabBarView(
                      controller: _tabController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildAllChannelsList(),
                        _buildRecentChannelsList(),
                        _buildFavoriteChannelsList(),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
        Container(
          width: 1,
          color: Colors.white.withValues(alpha: 0.08),
        ),
        Expanded(
          child: Container(
            color: Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Stack(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: screenWidth - sidePanelWidth - 40,
                    ),
                    child: _buildPlayer(),
                  ),
                ),
                Positioned(
                  top: 4,
                  left: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 20),
                    onPressed: () {
                      _disposePlayer();
                      _restoreDashboardOrientation();
                      setState(() {
                        _showGridView = true;
                        _currentPlayingName = null;
                        _currentPlayingKey = null;
                        _currentPlayingIndex = null;
                      });
                    },
                    tooltip: 'Back to channels',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Player Widget ---
  Widget _buildPlayer({double videoAspectRatio = 16 / 9}) {
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          // Title row with controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              children: [
                // Channel name
                Expanded(
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: AppColors.primaryColor,
                          fontSize: 12,
                          fontFamily: 'youtubeSansSemiBold',
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_currentPlayingName != null)
                        Expanded(
                          child: Text(
                            _currentPlayingName ?? '',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontFamily: 'youtubeSansSemiBold',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
                // Controls
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Airplay (iOS only)
                    if (Platform.isIOS &&
                        (_playerController != null ||
                            _iosVideoController != null))
                      const NativeAirPlayButton(),
                    // Chromecast
                    if (_playerController != null ||
                        _iosVideoController != null)
                      IconButton(
                        icon: Icon(
                          CastService.to.isCasting.value
                              ? Icons.cast_connected
                              : Icons.cast,
                          color: Colors.white,
                          size: 20,
                        ),
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: () {
                          if (CastService.to.isCasting.value) {
                            videoPlayerViewModel.showCastControls(context);
                          } else {
                            CastService.to.showDeviceDialog(context);
                          }
                        },
                        tooltip: 'Cast',
                      ),
                    // PiP
                    if (_playerController != null ||
                        _iosVideoController != null)
                      IconButton(
                        icon: const Icon(Icons.picture_in_picture_alt,
                            color: Colors.white, size: 20),
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: () async {
                          debugPrint('[EPG Dashboard] PiP button tapped');
                          if (Platform.isAndroid) {
                            const platform =
                                MethodChannel('pip_permission_channel');
                            bool permission = false;
                            try {
                              final result = await platform
                                  .invokeMethod('checkPiPPermission');
                              permission = result as bool;
                            } catch (e) {
                              debugPrint(
                                  '[EPG Dashboard] PiP permission error: $e');
                            }
                            if (permission) {
                              FlPiP().enable(
                                ios: const FlPiPiOSConfig(),
                                android: const FlPiPAndroidConfig(
                                  aspectRatio: Rational.landscape(),
                                ),
                              );
                            } else {
                              debugPrint(
                                  '[EPG Dashboard] PiP permission denied, opening settings');
                            }
                          } else {
                            FlPiP().enable(
                              ios: const FlPiPiOSConfig(),
                              android: const FlPiPAndroidConfig(
                                aspectRatio: Rational.landscape(),
                              ),
                            );
                          }
                        },
                        tooltip: 'Picture in Picture',
                      ),
                    // Fullscreen
                    if (_playerController != null ||
                        _iosVideoController != null)
                      IconButton(
                        icon: const Icon(Icons.fullscreen,
                            color: Colors.white, size: 24),
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: _openFullscreenPlayer,
                        tooltip: 'Fullscreen',
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Player area (16:9)
          AspectRatio(
            aspectRatio: videoAspectRatio,
            child: GestureDetector(
              onTap: (_playerController != null || _iosVideoController != null)
                  ? _toggleMiniPlayerControls
                  : null,
              child: Stack(
                children: [
                  // Actual player
                  if (_playerController != null && Platform.isAndroid)
                    BetterPlayer(controller: _playerController!)
                  else if (_iosVideoController != null && Platform.isIOS)
                    Video(
                      controller: _iosVideoController!,
                      fill: Colors.black,
                      controls: NoVideoControls,
                    )
                  else
                    Container(
                      color: Colors.black,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.live_tv,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.3)),
                            const SizedBox(height: 8),
                            Text(
                              'Select a channel to play',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  // Loading spinner
                  if (_isPlayerLoading)
                    const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primaryColor),
                    ),
                  // Mini player controls overlay
                  if (_showMiniPlayerControls &&
                      (_playerController != null ||
                          _iosVideoController != null))
                    Container(
                      color: Colors.black.withOpacity(0.5),
                      child: Row(
                        children: [
                          // Brightness slider (left side, vertical)
                          SizedBox(
                            width: 50,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.brightness_6,
                                    color: Colors.white, size: 18),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 80,
                                  child: RotatedBox(
                                    quarterTurns: -1,
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 3,
                                        thumbShape: const RoundSliderThumbShape(
                                            enabledThumbRadius: 6),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                                overlayRadius: 12),
                                        activeTrackColor: Colors.white,
                                        inactiveTrackColor: Colors.white30,
                                        thumbColor: Colors.white,
                                      ),
                                      child: Slider(
                                        value: _brightnessValue,
                                        min: 0.0,
                                        max: 1.0,
                                        onChanged: (value) {
                                          setState(
                                              () => _brightnessValue = value);
                                          ScreenBrightness()
                                              .setApplicationScreenBrightness(
                                                  value);
                                          _startHideControlsTimer();
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Play/Pause button (center)
                          Expanded(
                            child: Center(
                              child: IconButton(
                                onPressed: _togglePlayPause,
                                icon: Icon(
                                  _isPlaying
                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_filled,
                                  color: Colors.white,
                                  size: 56,
                                ),
                              ),
                            ),
                          ),
                          // Volume slider (right side, vertical)
                          SizedBox(
                            width: 50,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _volumeValue == 0
                                      ? Icons.volume_off
                                      : Icons.volume_up,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 80,
                                  child: RotatedBox(
                                    quarterTurns: -1,
                                    child: SliderTheme(
                                      data: SliderTheme.of(context).copyWith(
                                        trackHeight: 3,
                                        thumbShape: const RoundSliderThumbShape(
                                            enabledThumbRadius: 6),
                                        overlayShape:
                                            const RoundSliderOverlayShape(
                                                overlayRadius: 12),
                                        activeTrackColor: Colors.white,
                                        inactiveTrackColor: Colors.white30,
                                        thumbColor: Colors.white,
                                      ),
                                      child: Slider(
                                        value: _volumeValue,
                                        min: 0.0,
                                        max: 1.0,
                                        onChanged: (value) {
                                          setState(() => _volumeValue = value);
                                          VolumeController.instance
                                              .setVolume(value);
                                          _startHideControlsTimer();
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Auto-skip countdown overlay
                  if (_isAutoSkipping)
                    Container(
                      color: Colors.black.withOpacity(0.8),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline,
                                color: Colors.white, size: 36),
                            const SizedBox(height: 10),
                            const Text(
                              'Channel unavailable',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontFamily: 'youtubeSansSemiBold',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Playing next channel in $_autoSkipCountdown...',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontFamily: 'youtubeSans',
                              ),
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: () {
                                _autoSkipTimer?.cancel();
                                setState(() {
                                  _isAutoSkipping = false;
                                  _autoSkipCountdown = 0;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 6),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.white54),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontFamily: 'youtubeSans',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Tab Bar ---
  Widget _buildTabBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkGreyColor,
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: EdgeInsets.zero,
          indicator: BoxDecoration(
            color: const Color(0xFF1E9CA4),
            borderRadius: BorderRadius.circular(8),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: AppColors.whiteColor,
          unselectedLabelColor: AppColors.whiteColor,
          labelStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'youtubeSansSemiBold'),
          unselectedLabelStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              fontFamily: 'youtubeSans'),
          labelPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Recent'),
            Tab(text: 'Favorites'),
          ],
        ),
      ),
    );
  }

  // --- Category & Search ---
  Widget _buildCategoryAndSearch({bool showCategorySelector = true}) {
    return Container(
      color: AppColors.darkGreyColor,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      child: Column(
        children: [
          if (showCategorySelector) ...[
            Builder(
              builder: (context) {
                final keys = _getCategoryKeys();
                if (keys.isEmpty) {
                  return const SizedBox.shrink();
                }
                if (selectedCategory == null ||
                    !keys.contains(selectedCategory)) {
                  selectedCategory = keys.first;
                }
                return Container(
                  height: 43,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.greyColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCategory,
                      isExpanded: true,
                      dropdownColor: AppColors.darkGreyColor,
                      icon: const Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.whiteColor,
                        size: 24,
                      ),
                      style: const TextStyle(
                        color: AppColors.whiteColor,
                        fontSize: 16,
                        fontFamily: 'youtubeSansSemiBold',
                      ),
                      items: keys.map((key) {
                        final count =
                            loginViewModel.liveTvDetailAllData[key]?.length ??
                                0;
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
                        setState(() => selectedCategory = val);
                      },
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
          ],
          // Search bar
          SizedBox(
            height: 41,
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppColors.whiteColor, fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Search channels...',
                hintStyle: TextStyle(
                    color: AppColors.greyColor.withValues(alpha: 0.7),
                    fontSize: 16),
                prefixIcon: const Icon(Icons.search,
                    color: AppColors.greyColor, size: 22),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.greyColor, size: 19),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.backgroundColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(
                      color: AppColors.greyColor.withValues(alpha: 0.4)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide(
                      color: AppColors.greyColor.withValues(alpha: 0.4)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: AppColors.primaryColor),
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
        ],
      ),
    );
  }

  // --- Time Header ---
  Widget _buildTimeHeader() {
    return Container(
      height: 38,
      color: AppColors.primaryColor,
      child: Row(
        children: [
          Container(
            width: 134,
            alignment: Alignment.center,
            child: const Text(
              'Today',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontFamily: 'youtubeSansSemiBold'),
            ),
          ),
          ..._timeSlots.map((slot) {
            final timeStr =
                '${slot.hour > 12 ? slot.hour - 12 : slot.hour == 0 ? 12 : slot.hour}:${slot.minute.toString().padLeft(2, '0')} ${slot.hour >= 12 ? 'PM' : 'AM'}';
            return Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3), width: 0.5),
                  ),
                ),
                child: Text(
                  timeStr,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontFamily: 'youtubeSans'),
                ),
              ),
            );
          }),
          // Trailing spacer to match favorite heart column in channel rows
          const SizedBox(width: 36),
        ],
      ),
    );
  }

  // --- All Channels List ---
  Widget _buildAllChannelsList() {
    final channels = _getChannelsForTab();
    if (channels.isEmpty) {
      return _emptyWidget('No channels found');
    }
    return ListView.builder(
      controller: _channelScrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        return _buildChannelRow(
          channel: channel,
          key: selectedCategory!,
          index: index,
        );
      },
    );
  }

  // --- Recent Channels List ---
  Widget _buildRecentChannelsList() {
    return ValueListenableBuilder(
      valueListenable:
          Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv)
              .listenable(),
      builder: (context, box, _) {
        if (loginViewModel.userProfileInformation.value == null) {
          return _emptyWidget('No recently watched channels');
        }
        final currentUser =
            loginViewModel.userProfileInformation.value!.userName;
        final userIndex = box.values
            .toList()
            .indexWhere((model) => model.name == currentUser);

        if (userIndex == -1) {
          return _emptyWidget('No recently watched channels');
        }

        final userWatched = box.getAt(userIndex);
        final recentlyWatchedList = userWatched?.recentlyModelData ?? [];

        if (recentlyWatchedList.isEmpty) {
          return _emptyWidget('No recently watched channels');
        }

        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemCount: recentlyWatchedList.length,
          itemBuilder: (context, index) {
            final item = recentlyWatchedList[index];
            LiveTvDetailDataModel? foundChannel;
            String? foundKey;
            int? foundIndex;
            for (var entry in loginViewModel.liveTvDetailAllData.entries) {
              try {
                final ch = entry.value.firstWhere((c) => c.name == item.name);
                foundChannel = ch;
                foundKey = entry.key;
                foundIndex = entry.value.indexOf(ch);
                break;
              } catch (_) {}
            }
            if (foundChannel == null || foundKey == null) {
              return const SizedBox.shrink();
            }
            return _buildChannelRow(
              channel: foundChannel,
              key: foundKey,
              index: foundIndex!,
            );
          },
        );
      },
    );
  }

  // --- Favorites Channels List ---
  Widget _buildFavoriteChannelsList() {
    return ValueListenableBuilder(
      valueListenable:
          Hive.box<ProfileFavoriteModel>("favoriteLiveTv").listenable(),
      builder: (context, items, _) {
        if (loginViewModel.userProfileInformation.value == null) {
          return _emptyWidget('No favorite channels');
        }
        final profileIndex = items.keys
            .toList()
            .indexOf(loginViewModel.userProfileInformation.value!.name);
        if (profileIndex < 0) return _emptyWidget('No favorite channels');

        final ProfileFavoriteModel profileFavoriteModel =
            items.values.toList()[profileIndex];
        final List<FavoriteModel> favoriteList =
            profileFavoriteModel.favoriteModelData;

        if (favoriteList.isEmpty) {
          return _emptyWidget('No favorite channels');
        }

        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          itemCount: favoriteList.length,
          itemBuilder: (context, index) {
            final fav = favoriteList[index];
            final channelList = loginViewModel.liveTvDetailAllData[fav.key];
            if (channelList == null || fav.index >= channelList.length) {
              return const SizedBox.shrink();
            }
            return _buildChannelRow(
              channel: channelList[fav.index],
              key: fav.key,
              index: fav.index,
            );
          },
        );
      },
    );
  }

  // --- Channel Row Widget ---
  Widget _buildChannelRow({
    required LiveTvDetailDataModel channel,
    required String key,
    required int index,
  }) {
    bool isFavorite = false;
    try {
      final box = Hive.box<ProfileFavoriteModel>("favoriteLiveTv");
      final profileIndex = box.keys
          .toList()
          .indexOf(loginViewModel.userProfileInformation.value!.name);
      if (profileIndex >= 0) {
        final profile = box.values.toList()[profileIndex];
        isFavorite =
            profile.favoriteModelData.any((f) => f.name == channel.name);
      }
    } catch (_) {}

    final isCurrentlyPlaying =
        _currentPlayingKey == key && _currentPlayingIndex == index;

    return InkWell(
      onTap: () => _playChannel(channel, key, index),
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: isCurrentlyPlaying
              ? AppColors.primaryColor.withValues(alpha: 0.15)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(
                color: AppColors.greyColor.withValues(alpha: 0.2), width: 0.5),
          ),
        ),
        child: Row(
          children: [
            // Channel logo + name
            const SizedBox(width: 7),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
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
            SizedBox(
              width: 84,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.whiteColor,
                      fontSize: 11,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  if (isCurrentlyPlaying)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/icons/live-streaming.png',
                          width: 10,
                          height: 10,
                          color: AppColors.primaryColor,
                        ),
                        const SizedBox(width: 2),
                        const Flexible(
                          child: Text(
                            'WATCHING',
                            style: TextStyle(
                              color: AppColors.primaryColor,
                              fontSize: 8,
                              fontFamily: 'youtubeSansSemiBold',
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            // EPG time slots
            ..._timeSlots.map((slot) {
              final epgTitle = _getEpgForSlot(channel, slot);
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                          color: AppColors.greyColor.withValues(alpha: 0.15),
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
                          ? AppColors.greyColor.withValues(alpha: 0.6)
                          : AppColors.whiteColor,
                      fontSize: 11,
                      fontFamily: 'youtubeSans',
                    ),
                  ),
                ),
              );
            }),
            // Favorite heart
            SizedBox(
              width: 36,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite
                      ? AppColors.primaryColor
                      : AppColors.greyColor.withValues(alpha: 0.5),
                  size: 19,
                ),
                onPressed: () {
                  favoriteViewModel.addOrRemoveFromFavorites(
                    key: key,
                    index: index,
                    name: channel.name,
                    type: 'live tv',
                    dataType: 'favoriteLiveTv',
                    context: context,
                    action: isFavorite ? "Remove" : "Add",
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

  Widget _emptyWidget(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset("assets/icons/empty_icon.svg", height: 50),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(
                color: AppColors.greyColor,
                fontSize: 13,
                fontFamily: 'youtubeSansSemiBold'),
          ),
        ],
      ),
    );
  }
}
