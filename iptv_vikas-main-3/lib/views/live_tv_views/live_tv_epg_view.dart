import 'dart:async';
import 'dart:io';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../view_models/video_player_view_model.dart';


import '../../app_constant.dart';
import '../../components/image_custom_widget.dart';
import '../../models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import '../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../models/recently_watched_model.dart';
import '../../routes/app_pages.dart';
import '../../src/colors/colors.dart';
import '../../view_models/favorite_view_model.dart';
import '../../view_models/login_view_model.dart';

class LiveTvEpgView extends StatefulWidget {
  const LiveTvEpgView({super.key});

  @override
  State<LiveTvEpgView> createState() => _LiveTvEpgViewState();
}

class _LiveTvEpgViewState extends State<LiveTvEpgView>
    with SingleTickerProviderStateMixin {
  final LoginViewModel loginViewModel = Get.find();
  final FavoriteViewModel favoriteViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();


  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _channelScrollController = ScrollController();

  String? selectedCategory;
  String _searchQuery = '';

  // Mini player state
  BetterPlayerController? _miniPlayerController;
  String? _currentPlayingName;
  String? _currentPlayingLogo;
  String? _currentPlayingKey;
  int? _currentPlayingIndex;
  bool _isPlayerLoading = false;

  // EPG time slots
  late List<DateTime> _timeSlots;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Initialize with first category
    if (loginViewModel.liveTvDetailAllData.isNotEmpty) {
      selectedCategory = loginViewModel.liveTvDetailAllData.keys.first;
    }

    // Generate 4 time slots at 30-min intervals from current time
    _generateTimeSlots();

    // Get arguments if navigated with a specific category
    final args = Get.arguments;
    if (args != null && args is List && args.isNotEmpty) {
      selectedCategory = args[0] as String?;
    }

    _listen(loginViewModel.gotLiveTvData);
  }

  void _listen(dynamic rx) {
    _subscriptions.add(rx.listen((_) {
      if (mounted) {
        setState(() {});
      }
    }));
  }

  void _generateTimeSlots() {
    final now = DateTime.now();
    // Round down to nearest 30 min
    final minutes = now.minute < 30 ? 0 : 30;
    final base = DateTime(now.year, now.month, now.day, now.hour, minutes);
    _timeSlots = List.generate(4, (i) => base.add(Duration(minutes: i * 30)));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _channelScrollController.dispose();
    _miniPlayerController?.dispose();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  // --- Player Logic ---

  void _playChannel(LiveTvDetailDataModel channel, String key, int index) {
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


    // Save to recently watched
    _saveToRecentlyWatched(key, index);

    setState(() {
      _currentPlayingName = channel.name;
      _currentPlayingLogo = channel.logo;
      _currentPlayingKey = key;
      _currentPlayingIndex = index;
      _isPlayerLoading = true;
    });

    // Dispose old controller
    _miniPlayerController?.dispose();

    if (Platform.isAndroid) {
      try {
        _miniPlayerController = BetterPlayerController(
          BetterPlayerConfiguration(
            autoPlay: true,
            fit: BoxFit.contain,
            aspectRatio: 16 / 9,
            handleLifecycle: true,
            controlsConfiguration: const BetterPlayerControlsConfiguration(
              showControls: false,
            ),
          ),
          betterPlayerDataSource: BetterPlayerDataSource(
            BetterPlayerDataSourceType.network,
            videoUrl,
            liveStream: true,
            headers: {
              if (channel.httpReferrer != null && channel.httpReferrer!.isNotEmpty)
                'Referer': channel.httpReferrer!,
              if (channel.httpUserAgent != null && channel.httpUserAgent!.isNotEmpty)
                'User-Agent': channel.httpUserAgent!,
            },
          ),
        );

        _miniPlayerController!.addEventsListener((event) {
          if (event.betterPlayerEventType == BetterPlayerEventType.initialized ||
              event.betterPlayerEventType == BetterPlayerEventType.play) {
            if (mounted) setState(() => _isPlayerLoading = false);
          }
          if (event.betterPlayerEventType == BetterPlayerEventType.exception) {
            if (mounted) setState(() => _isPlayerLoading = false);
            debugPrint('[EPG MiniPlayer] Player exception for: ${channel.name}');
          }
        });

        // Fallback: Clear loading after 3 seconds if events don't fire
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted && _isPlayerLoading) {
            setState(() => _isPlayerLoading = false);
          }
        });
      } catch (e) {
        debugPrint('[EPG MiniPlayer] Error initializing player: $e');
        if (mounted) setState(() => _isPlayerLoading = false);
      }
    } else {
      // iOS - navigate to full player
      Get.toNamed(Routes.videoPlayerView, arguments: [
        videoUrl,
        channel.logo,
        channel.name,
        "live tv",
        key,
        index,
        channel.httpReferrer,
        channel.httpUserAgent,
      ]);
      setState(() => _isPlayerLoading = false);
    }
  }

  void _openFullScreen() {
    if (_currentPlayingKey == null || _currentPlayingIndex == null) return;
    final channels = loginViewModel.liveTvDetailAllData[_currentPlayingKey!];
    if (channels == null || _currentPlayingIndex! >= channels.length) return;
    final channel = channels[_currentPlayingIndex!];
    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: channel.streamId,
      m3uPlayUrl: channel.m3uPlayUrl,
      streamType: "live tv",
    );

    // Dispose mini player before navigating
    _miniPlayerController?.pause();
    _miniPlayerController?.dispose();
    _miniPlayerController = null;

    // Force landscape so the player opens in landscape immediately
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.toNamed(Routes.videoPlayerView, arguments: [
        videoUrl,
        channel.logo,
        channel.name,
        "live tv",
        _currentPlayingKey,
        _currentPlayingIndex,
        channel.httpReferrer,
        channel.httpUserAgent,
      ]);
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

  /// Save channel to recently watched
  void _saveToRecentlyWatched(String keyValue, int index) {
    if (loginViewModel.userProfileInformation.value == null) return;
    final channels = loginViewModel.liveTvDetailAllData[keyValue];
    if (channels == null || index >= channels.length) return;
    final box = Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
    final liveTv = channels[index];
    final currentUser = loginViewModel.userProfileInformation.value!.userName;

    final newFavorite = FavoriteModel(
      key: keyValue,
      index: index,
      type: "livetv",
      name: liveTv.name,
    );

    int userIndex = box.values.toList().indexWhere((model) => model.name == currentUser);
    if (userIndex >= 0) {
      RecentlyWatchedModel existingModel = box.getAt(userIndex)!;
      final updatedList = List<FavoriteModel>.from(existingModel.recentlyModelData)
        ..removeWhere((m) => m.name == liveTv.name)
        ..insert(0, newFavorite);
      if (updatedList.length > 20) updatedList.removeRange(20, updatedList.length);
      box.putAt(userIndex, RecentlyWatchedModel(name: currentUser, recentlyModelData: updatedList));
    } else {
      box.add(RecentlyWatchedModel(name: currentUser, recentlyModelData: [newFavorite]));
    }
  }

  /// Get EPG program for a channel at a specific time slot
  String _getEpgForSlot(LiveTvDetailDataModel channel, DateTime slotStart) {
    final slotEnd = slotStart.add(const Duration(minutes: 30));
    final epgChannelId = channel.epgChannelId;

    if (epgChannelId.isEmpty) return '';
    if (!loginViewModel.epgData.containsKey(epgChannelId)) return '';

    final data = loginViewModel.epgData[epgChannelId];

    if (data is Map && data.containsKey('programmes')) {
      final programs = data['programmes'];
      if (programs is List) {
        for (var program in programs) {
          try {
            final startStr = program['start']?.toString() ?? '';
            final stopStr = program['stop']?.toString() ?? '';
            if (startStr.length < 14 || stopStr.length < 14) continue;

            final pStart = DateTime.parse(
                '${startStr.substring(0, 8)}T${startStr.substring(8)}');
            final pStop = DateTime.parse(
                '${stopStr.substring(0, 8)}T${stopStr.substring(8)}');

            // Check if program overlaps with this slot
            if (pStart.isBefore(slotEnd) && pStop.isAfter(slotStart)) {
              return program['title']?.toString() ?? '';
            }
          } catch (_) {}
        }
      }
    } else if (data is List) {
      for (var program in data) {
        try {
          final startStr = program['start']?.toString() ?? '';
          final stopStr = program['stop']?.toString() ?? '';
          if (startStr.length < 14 || stopStr.length < 14) continue;

          final pStart = DateTime.parse(
              '${startStr.substring(0, 8)}T${startStr.substring(8)}');
          final pStop = DateTime.parse(
              '${stopStr.substring(0, 8)}T${stopStr.substring(8)}');

          if (pStart.isBefore(slotEnd) && pStop.isAfter(slotStart)) {
            return program['title']?.toString() ?? '';
          }
        } catch (_) {}
      }
    }
    return '';
  }

  /// Get current EPG program for a channel
  String _getCurrentEpg(LiveTvDetailDataModel channel) {
    final result = loginViewModel.getEpgByChannelId(channel.epgChannelId);
    if (result != null) return result.title ?? '';
    return '';
  }

  // --- BUILD ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            // Mini Player
            _buildMiniPlayer(),
            // Tabs
            _buildTabBar(),
            // Category dropdown + search
            _buildCategoryAndSearch(),
            // Time header
            _buildTimeHeader(),
            // Channel list
            Expanded(
              child: !loginViewModel.gotLiveTvData.value
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryColor,
                      ),
                    )
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildAllChannelsList(),
                        _buildRecentChannelsList(),
                        _buildFavoriteChannelsList(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Mini Player ---

  Widget _buildMiniPlayer() {
    return Container(
      color: Colors.black,
      child: Column(
        children: [
          // Close / title row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
                  onPressed: () => Get.back(),
                ),
                if (_currentPlayingName != null)
                  Expanded(
                    child: Text(
                      _currentPlayingName ?? '',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontFamily: 'youtubeSansSemiBold'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_miniPlayerController != null)
                      IconButton(
                        icon: const Icon(Icons.fullscreen,
                            color: Colors.white, size: 22),
                        onPressed: _openFullScreen,
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Player area (16:9)
          AspectRatio(
            aspectRatio: 16 / 9,
            child: _miniPlayerController != null && Platform.isAndroid
                ? Stack(
                    children: [
                      BetterPlayer(controller: _miniPlayerController!),
                      if (_isPlayerLoading)
                        const Center(
                          child: CircularProgressIndicator(
                              color: AppColors.primaryColor),
                        ),
                      // Tap to toggle play/pause
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () {
                            if (_miniPlayerController!.isPlaying() ?? false) {
                              _miniPlayerController!.pause();
                            } else {
                              _miniPlayerController!.play();
                            }
                          },
                        ),
                      ),
                    ],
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
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 14),
                          ),
                        ],
                      ),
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
        border: Border(
          bottom: BorderSide(
            color: AppColors.primaryColor,
            width: 2.0,
          ),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFF1E9CA4), // Teal background for selected tab
          borderRadius: BorderRadius.circular(6),
        ),
        indicatorSize: TabBarIndicatorSize.label,
        indicatorPadding: const EdgeInsets.symmetric(horizontal: -20, vertical: -2),
        labelColor: AppColors.whiteColor,
        unselectedLabelColor: AppColors.greyColor,
        labelStyle: const TextStyle(
            fontSize: 18, fontFamily: 'youtubeSansSemiBold'),
        unselectedLabelStyle:
            const TextStyle(fontSize: 14, fontFamily: 'youtubeSans'),
        labelPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        tabs: const [
          Tab(text: 'All'),
          Tab(text: 'Recent'),
          Tab(text: 'Favorites'),
        ],
      ),
    );
  }

  // --- Category & Search ---

  Widget _buildCategoryAndSearch() {
    return Container(
      color: AppColors.darkGreyColor,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        children: [
          Builder(builder: (context) {
            final keys = loginViewModel.liveTvDetailAllData.keys.toList();
            if (keys.isEmpty) return const SizedBox.shrink();
            if (selectedCategory == null || !keys.contains(selectedCategory)) {
              selectedCategory = keys.first;
            }
            return Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.backgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.greyColor.withValues(alpha: 0.4),
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  dropdownColor: AppColors.darkGreyColor,
                  icon: const Icon(Icons.arrow_drop_down,
                      color: AppColors.whiteColor),
                  style: const TextStyle(
                    color: AppColors.whiteColor,
                    fontSize: 14,
                    fontFamily: 'youtubeSansSemiBold',
                  ),
                  items: keys.map((key) {
                    final count =
                        loginViewModel.liveTvDetailAllData[key]?.length ?? 0;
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
          }),
          const SizedBox(height: 8),
          // Search bar
          SizedBox(
            height: 38,
            child: TextField(
              controller: _searchController,
              style: const TextStyle(
                  color: AppColors.whiteColor, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search channels...',
                hintStyle: TextStyle(
                    color: AppColors.greyColor.withValues(alpha: 0.7),
                    fontSize: 14),
                prefixIcon: const Icon(Icons.search,
                    color: AppColors.greyColor, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.greyColor, size: 18),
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
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                      color: AppColors.greyColor.withValues(alpha: 0.4)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                      color: AppColors.greyColor.withValues(alpha: 0.4)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: AppColors.primaryColor),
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
      height: 36,
      color: AppColors.primaryColor,
      child: Row(
        children: [
          // "Today" label
          Container(
            width: 80,
            alignment: Alignment.center,
            child: const Text(
              'Today',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontFamily: 'youtubeSansSemiBold'),
            ),
          ),
          // Time slots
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
      physics: const BouncingScrollPhysics(),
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
          Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv).listenable(),
      builder: (context, box, _) {
        if (loginViewModel.userProfileInformation.value == null) return _emptyWidget('No recently watched channels');
        final currentUser = loginViewModel.userProfileInformation.value!.userName;
        final userIndex = box.values.toList().indexWhere((model) => model.name == currentUser);

        if (userIndex == -1) return _emptyWidget('No recently watched channels');

        final userWatched = box.getAt(userIndex);
        final recentlyWatchedList = userWatched?.recentlyModelData ?? [];

        if (recentlyWatchedList.isEmpty) return _emptyWidget('No recently watched channels');

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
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
        if (loginViewModel.userProfileInformation.value == null) return _emptyWidget('No favorite channels');
        final profileIndex = items.keys.toList().indexOf(
            loginViewModel.userProfileInformation.value!.name);
        if (profileIndex < 0) return _emptyWidget('No favorite channels');

        final ProfileFavoriteModel profileFavoriteModel =
            items.values.toList()[profileIndex];
        final List<FavoriteModel> favoriteList =
            profileFavoriteModel.favoriteModelData;

        if (favoriteList.isEmpty) {
          return _emptyWidget('No favorite channels');
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          itemCount: favoriteList.length,
          itemBuilder: (context, index) {
            final fav = favoriteList[index];
            final channelList =
                loginViewModel.liveTvDetailAllData[fav.key];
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
    // Check if favorite
    bool isFavorite = false;
    try {
      final box = Hive.box<ProfileFavoriteModel>("favoriteLiveTv");
      final profileIndex = box.keys.toList().indexOf(
          loginViewModel.userProfileInformation.value!.name);
      if (profileIndex >= 0) {
        final profile = box.values.toList()[profileIndex];
        isFavorite = profile.favoriteModelData
            .any((f) => f.name == channel.name);
      }
    } catch (_) {}

    // Check if this channel is currently playing
    final isCurrentlyPlaying = _currentPlayingKey == key && _currentPlayingIndex == index;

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
                color: AppColors.greyColor.withValues(alpha: 0.2),
                width: 0.5),
          ),
        ),
        child: Row(
          children: [
            // Channel logo + name
            SizedBox(
              width: 80,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 8),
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
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          channel.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.whiteColor,
                            fontSize: 11,
                            fontFamily: 'youtubeSansSemiBold',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (isCurrentlyPlaying)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/icons/live-streaming.png',
                            width: 12,
                            height: 12,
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
            // EPG time slots
            ..._timeSlots.map((slot) {
              final epgTitle = _getEpgForSlot(channel, slot);
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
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
                      fontSize: 10,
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
          SvgPicture.asset("assets/icons/empty_icon.svg", height: 60),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
                color: AppColors.greyColor,
                fontSize: 14,
                fontFamily: 'youtubeSansSemiBold'),
          ),
        ],
      ),
    );
  }
}
