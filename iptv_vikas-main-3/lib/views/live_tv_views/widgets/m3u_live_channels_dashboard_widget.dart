import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:flutter/material.dart';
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
import '../../../routes/app_pages.dart';
import '../../../services/cast_service.dart';
import '../../../services/pip_service.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/dashboard_view_model.dart';
import '../../../view_models/favorite_view_model.dart';
import '../../../view_models/login_view_model.dart';
import '../../video_player_views/widgets/native_air_play_button.dart';
import '../../../view_models/video_player_view_model.dart';

/// M3U Live Channels Dashboard
/// Portrait layout: mini player (16:9) at top + tabs (All/Recent/Favorites)
/// + category dropdown + search bar + channel list.
/// No EPG time-slot header or EPG program data (M3U has no EPG).
class M3uLiveChannelsDashboardWidget extends StatefulWidget {
  const M3uLiveChannelsDashboardWidget({super.key});

  @override
  State<M3uLiveChannelsDashboardWidget> createState() =>
      _M3uLiveChannelsDashboardWidgetState();
}

class _M3uLiveChannelsDashboardWidgetState
    extends State<M3uLiveChannelsDashboardWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final DashboardViewModel dashboardViewModel = Get.find();
  LoginViewModel loginViewModel = Get.find();
  FavoriteViewModel favoriteViewModel = Get.find();
  VideoPlayerViewModel videoPlayerViewModel = Get.find();

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _channelScrollController = ScrollController();

  String? selectedCategory;
  String _searchQuery = '';

  // Mini player state (Android - BetterPlayer)
  BetterPlayerController? _playerController;
  // Mini player state (iOS - media_kit)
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

  // Mini player controls state
  bool _showMiniPlayerControls = false;
  bool _isPlaying = true;
  Timer? _hideControlsTimer;
  double _volumeValue = 0.5;
  double _brightnessValue = 0.5;

  // Grid vs Player+Channel list mode
  bool _showGridView = true;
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
    debugPrint('[M3U Dashboard] initState');
    _tabController = TabController(length: 3, vsync: this);

    if (loginViewModel.liveTvDetailAllData.isNotEmpty) {
      final keys = loginViewModel.liveTvDetailAllData.keys
          .where((k) => k.toLowerCase() != 'all')
          .toList();
      if (keys.isNotEmpty) {
        selectedCategory = keys.first;
      }
    }

    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
    });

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

  // Mini player control methods
  void _toggleMiniPlayerControls() {
    setState(() {
      _showMiniPlayerControls = !_showMiniPlayerControls;
    });
    if (_showMiniPlayerControls) {
      _startHideControlsTimer();
    }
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

    if (Platform.isAndroid && _playerController != null) {
      if (_isPlaying) {
        _playerController!.pause();
      } else {
        _playerController!.play();
      }
    } else if (Platform.isIOS && _iosPlayer != null) {
      if (_isPlaying) {
        _iosPlayer!.pause();
      } else {
        _iosPlayer!.play();
      }
    }
    setState(() => _isPlaying = !_isPlaying);
    _startHideControlsTimer();
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _showMiniPlayerControls = false);
      }
    });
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
        '[M3U Dashboard] Auto-skipping to next channel: ${nextChannel.name} (index $nextIndex)');
    setState(() => _isAutoSkipping = false);
    _playChannel(nextChannel, selectedCategory ?? '', nextIndex);
  }

  @override
  void dispose() {
    debugPrint('[M3U Dashboard] dispose');
    WidgetsBinding.instance.removeObserver(this);
    _deviceOrientationSubscription?.cancel();
    _autoSkipTimer?.cancel();
    _hideControlsTimer?.cancel();
    VolumeController.instance.removeListener();
    _tabController.dispose();
    _searchController.dispose();
    _channelScrollController.dispose();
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

  // ── Player helpers ──────────────────────────────────────────────────────────

  void _disposePlayer() {
    // Android - BetterPlayer
    final controller = _playerController;
    _playerController = null;
    if (controller != null) {
      debugPrint('[M3U Dashboard] Disposing BetterPlayer controller');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          controller.dispose();
        } catch (e) {
          debugPrint('[M3U Dashboard] Error disposing BetterPlayer: $e');
        }
      });
    }

    // iOS - media_kit
    _iosPlayer?.stop();
    _iosPlayer?.dispose();
    _iosPlayer = null;
    _iosVideoController = null;
    _iosPlayerReady = false;
  }

  Future<void> _playChannel(
      LiveTvDetailDataModel channel, String key, int index) async {
    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: channel.streamId,
      m3uPlayUrl: channel.m3uPlayUrl,
      streamType: "live tv",
    );

    // 🔴 IMPORTANT: Update cast media BEFORE player starts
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

    _saveToRecentlyWatched(key, index);
    await _enableMiniPlayerAutoRotation();

    setState(() {
      _currentPlayingName = channel.name;
      _currentPlayingKey = key;
      _currentPlayingIndex = index;
      _isPlayerLoading = true;
      _showGridView = false;
      _lastAppliedDashboardOrientation = null;
      _isPlaying = true;
      _showMiniPlayerControls = false;
      _autoSkipTimer?.cancel();
      _autoSkipCountdown = 0;
      _isAutoSkipping = false;
    });

    _disposePlayer();
    debugPrint(
        '[M3U Dashboard] Playing channel in dashboard mini player: ${channel.name} url=$videoUrl');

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
      debugPrint('[M3U Dashboard] BetterPlayer controller created');

      _playerController!.addEventsListener((event) {
        debugPrint(
            '[M3U Dashboard] Player event: ${event.betterPlayerEventType}');
        if (event.betterPlayerEventType == BetterPlayerEventType.initialized ||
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
          debugPrint('[M3U Dashboard] Player exception — starting auto-skip');
          if (mounted) {
            setState(() => _isPlayerLoading = false);
            _startAutoSkipCountdown();
          }
        }
      });

      // Fallback: if still loading after 20 seconds, channel is likely unavailable
      Future.delayed(const Duration(seconds: 20), () {
        if (mounted && _isPlayerLoading) {
          debugPrint('[M3U Dashboard] Loading timeout — starting auto-skip');
          setState(() => _isPlayerLoading = false);
          _startAutoSkipCountdown();
        }
      });
    } catch (e) {
      debugPrint('[M3U Dashboard] Error initializing player: $e');
      if (mounted) {
        setState(() => _isPlayerLoading = false);
        _startAutoSkipCountdown();
      }
    }
  }

  void _openFullscreenPlayer({bool fromRotation = false}) {
    if (!fromRotation) {
      _isOpeningFullscreenFromRotation = false;
    }
    if (_currentPlayingKey == null || _currentPlayingIndex == null) return;
    final channels = loginViewModel.liveTvDetailAllData[_currentPlayingKey];
    if (channels == null || _currentPlayingIndex! >= channels.length) return;

    final channel = channels[_currentPlayingIndex!];
    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: channel.streamId,
      m3uPlayUrl: channel.m3uPlayUrl,
      streamType: "live tv",
    );

    debugPrint(
        '[M3U Dashboard] Opening fullscreen player for: ${channel.name}');

    _disposePlayer();
    setState(() => _isPlayerLoading = false);

    // Force landscape so the player opens in landscape immediately
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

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

  // ── Data helpers ─────────────────────────────────────────────────────────────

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

  // ── BUILD ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        if (_showGridView) {
          return _buildGridLayout();
        }
        return _buildPlayerLayout();
      },
    );
  }

  /// Grid view of channels (initial screen)
  Widget _buildGridLayout() {
    final isLandscape =
        MediaQuery.of(context).size.width > MediaQuery.of(context).size.height;

    return Column(
      children: [
        if (isLandscape) _buildLandscapeMenuHeader(),
        _buildTabBar(),
        _buildCategoryAndSearch(showCategorySelector: false),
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
                _buildGridForRecentChannels(),
                _buildGridForFavoriteChannels(),
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _buildGridForChannels(List<LiveTvDetailDataModel> channels) {
    if (channels.isEmpty) return _emptyWidget('No channels found');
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
        return _buildGridCard(channel, selectedCategory ?? '', index);
      },
    );
  }

  Widget _buildGridForRecentChannels() {
    final box =
        Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
    final currentUser =
        loginViewModel.userProfileInformation.value?.userName ?? '';
    final userIndex =
        box.values.toList().indexWhere((m) => m.name == currentUser);
    if (userIndex < 0) return _emptyWidget('No recent channels');
    final recentList = box.getAt(userIndex)?.recentlyModelData ?? [];
    final List<LiveTvDetailDataModel> channels = [];
    for (final fav in recentList) {
      final ch = loginViewModel.liveTvDetailAllData[fav.key];
      if (ch != null && fav.index < ch.length) channels.add(ch[fav.index]);
    }
    return _buildGridForChannels(channels);
  }

  Widget _buildGridForFavoriteChannels() {
    final box = Hive.box<ProfileFavoriteModel>('favoriteLiveTv');
    final profileName = loginViewModel.userProfileInformation.value?.name ?? '';
    final profileIndex = box.keys.toList().indexOf(profileName);
    if (profileIndex < 0) return _emptyWidget('No favorite channels');
    final profileFav = box.values.toList()[profileIndex];
    final List<LiveTvDetailDataModel> channels = [];
    for (final fav in profileFav.favoriteModelData) {
      final ch = loginViewModel.liveTvDetailAllData[fav.key];
      if (ch != null && fav.index < ch.length) channels.add(ch[fav.index]);
    }
    return _buildGridForChannels(channels);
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
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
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

  Widget _buildPlayerLayout() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactLandscape = constraints.maxWidth > constraints.maxHeight;

        if (isCompactLandscape) {
          return _buildLandscapePlayerLayout();
        }

        return Column(
          children: [
            // Player with back-to-grid button
            Stack(
              children: [
                _buildPlayer(
                  videoAspectRatio: isCompactLandscape ? 2.7 : (16 / 9),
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
            _buildTabBar(),
            _buildCategoryAndSearch(),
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

  Widget _buildLandscapePlayerLayout() {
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

  // ── Mini Player Widget ────────────────────────────────────────────────────────

  Widget _buildPlayer({double videoAspectRatio = 16 / 9}) {
    return Container(
      color: Colors.black,
      child: GestureDetector(
        onTap: _toggleMiniPlayerControls,
        child: AspectRatio(
          aspectRatio: videoAspectRatio,
          child: Stack(
            children: [
              // Video player
              _playerController != null && Platform.isAndroid
                  ? BetterPlayer(controller: _playerController!)
                  : _iosVideoController != null && Platform.isIOS
                      ? Video(
                          controller: _iosVideoController!,
                          fill: Colors.black,
                          controls: NoVideoControls,
                        )
                      : Container(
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
                                      color:
                                          Colors.white.withValues(alpha: 0.5),
                                      fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ),
              // Loading indicator
              if (_isPlayerLoading)
                const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primaryColor),
                ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(44, 8, 8, 8),
                  color: Colors.black.withValues(alpha: 0.72),
                  child: Row(
                    children: [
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
                              fontSize: 13,
                              fontFamily: 'youtubeSansSemiBold',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Controls overlay
              if (_showMiniPlayerControls &&
                  (_playerController != null || _iosVideoController != null))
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
                                    overlayShape: const RoundSliderOverlayShape(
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
                                      setState(() => _brightnessValue = value);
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
                            icon: Icon(
                              _isPlaying
                                  ? Icons.pause_circle_filled
                                  : Icons.play_circle_filled,
                              color: Colors.white,
                              size: 48,
                            ),
                            onPressed: _togglePlayPause,
                          ),
                        ),
                      ),
                      // Volume slider (right side, vertical)
                      SizedBox(
                        width: 50,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.volume_up,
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
                                    overlayShape: const RoundSliderOverlayShape(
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
                        const SizedBox(height: 6),
                        const Text(
                          'Channel unavailable',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontFamily: 'youtubeSansSemiBold'),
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
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontFamily: 'youtubeSansSemiBold'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // Player controls at bottom right (cast, PiP, fullscreen)
              if (_playerController != null || _iosVideoController != null)
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Airplay (iOS only)
                      if (Platform.isIOS) const NativeAirPlayButton(),
                      // Chromecast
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
                      IconButton(
                        icon: const Icon(Icons.picture_in_picture_alt,
                            color: Colors.white, size: 20),
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: () async {
                          debugPrint('[M3U Dashboard] PiP button tapped');
                          setState(() => _showMiniPlayerControls = false);
                          await Get.find<PipService>().enterPipMode(
                            aspectRatioWidth: 4,
                            aspectRatioHeight: 3,
                          );
                        },
                        tooltip: 'Picture in Picture',
                      ),
                      // Fullscreen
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
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Tab Bar ───────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkGreyColor,
      ),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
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
        labelPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
        tabs: const [
          Tab(text: 'All'),
          Tab(text: 'Recent'),
          Tab(text: 'Favorites'),
        ],
      ),
    );
  }

  // ── Category Dropdown & Search ────────────────────────────────────────────────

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
                  height: 36,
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
                        size: 20,
                      ),
                      style: const TextStyle(
                        color: AppColors.whiteColor,
                        fontSize: 13,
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
            height: 34,
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppColors.whiteColor, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Search channels...',
                hintStyle: TextStyle(
                    color: AppColors.greyColor.withValues(alpha: 0.7),
                    fontSize: 13),
                prefixIcon: const Icon(Icons.search,
                    color: AppColors.greyColor, size: 18),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.greyColor, size: 16),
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

  // ── Channel Lists ─────────────────────────────────────────────────────────────

  Widget _buildAllChannelsList() {
    final channels = _getChannelsForTab();
    if (channels.isEmpty) {
      return _emptyWidget('No channels');
    }
    return ListView.builder(
      controller: _channelScrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        // Map back to original index in the category list (important for favorites/recently-watched)
        final originalIndex = loginViewModel
            .liveTvDetailAllData[selectedCategory]!
            .indexOf(channel);
        return _buildChannelRow(
          channel: channel,
          key: selectedCategory!,
          index: originalIndex,
        );
      },
    );
  }

  Widget _buildRecentChannelsList() {
    return ValueListenableBuilder(
      valueListenable:
          Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv)
              .listenable(),
      builder: (context, box, _) {
        if (loginViewModel.userProfileInformation.value == null) {
          return _emptyWidget('No recent');
        }
        final currentUser =
            loginViewModel.userProfileInformation.value!.userName;
        final userIndex = box.values
            .toList()
            .indexWhere((model) => model.name == currentUser);

        if (userIndex == -1) return _emptyWidget('No recent');

        final userWatched = box.getAt(userIndex);
        final recentlyWatchedList = userWatched?.recentlyModelData ?? [];

        if (recentlyWatchedList.isEmpty) return _emptyWidget('No recent');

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

  Widget _buildFavoriteChannelsList() {
    return ValueListenableBuilder(
      valueListenable:
          Hive.box<ProfileFavoriteModel>("favoriteLiveTv").listenable(),
      builder: (context, items, _) {
        if (loginViewModel.userProfileInformation.value == null) {
          return _emptyWidget('No favorites');
        }
        final profileIndex = items.keys
            .toList()
            .indexOf(loginViewModel.userProfileInformation.value!.name);
        if (profileIndex < 0) return _emptyWidget('No favorites');

        final ProfileFavoriteModel profileFavoriteModel =
            items.values.toList()[profileIndex];
        final List<FavoriteModel> favoriteList =
            profileFavoriteModel.favoriteModelData;

        if (favoriteList.isEmpty) return _emptyWidget('No favorites');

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

  // ── Channel Row ───────────────────────────────────────────────────────────────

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
        height: 60,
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
            const SizedBox(width: 8),
            // Channel logo
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(6),
              ),
              padding: const EdgeInsets.all(2),
              child: ImageCustomWidget(
                url: channel.logo,
                errorIcon: 'live_tv_icon',
                boxFit: BoxFit.contain,
                type: 'Live Tv',
              ),
            ),
            const SizedBox(width: 10),
            // Channel name + WATCHING indicator
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    channel.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isCurrentlyPlaying
                          ? AppColors.primaryColor
                          : AppColors.whiteColor,
                      fontSize: 13,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  if (isCurrentlyPlaying)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'assets/icons/live-streaming.png',
                            width: 10,
                            height: 10,
                            color: AppColors.primaryColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'WATCHING',
                            style: TextStyle(
                              color: AppColors.primaryColor,
                              fontSize: 9,
                              fontFamily: 'youtubeSansSemiBold',
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            // Favorite heart
            SizedBox(
              width: 40,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite
                      ? AppColors.primaryColor
                      : AppColors.greyColor.withValues(alpha: 0.5),
                  size: 20,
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

/// No-op controls overlay for media_kit Video widget (iOS mini player)
Widget NoVideoControls(VideoState state) => const SizedBox.shrink();
