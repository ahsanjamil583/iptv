import 'package:flutter/material.dart';
import 'package:get/get.dart';
// import 'package:flutter_vlc_player/flutter_vlc_player.dart'; // Package not in project
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/components/image_custom_widget.dart';
import 'package:quick_iptv_player/core/feed_ad_inserter.dart';
import 'package:quick_iptv_player/routes/app_pages.dart';
import 'package:flutter/services.dart';
import 'package:fl_pip/fl_pip.dart';
import 'package:quick_iptv_player/view_models/settings_view_model.dart';
import 'package:quick_iptv_player/components/native_ad_widget.dart';
import 'package:quick_iptv_player/models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import 'package:quick_iptv_player/services/cast_service.dart';
import 'package:quick_iptv_player/views/video_player_views/widgets/native_air_play_button.dart';

class LiveTvSplitScreenView extends StatefulWidget {
  final String? initialCategory;
  const LiveTvSplitScreenView({super.key, this.initialCategory});

  @override
  State<LiveTvSplitScreenView> createState() => _LiveTvSplitScreenViewState();
}

class _LiveTvSplitScreenViewState extends State<LiveTvSplitScreenView> {
  final LoginViewModel loginViewModel = Get.find();
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final SearchViewModel searchViewModel = Get.find();

  String? selectedCategory;
  int? selectedChannelIndex;
  List<LiveTvDetailDataModel> currentChannels = [];
  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) {
      selectedCategory = widget.initialCategory;
    } else if (loginViewModel.liveTvDetailAllData.isNotEmpty) {
      selectedCategory = loginViewModel.liveTvDetailAllData.keys.first;
    }
    _updateCurrentChannels();
  }

  void _updateCurrentChannels() {
    if (selectedCategory != null) {
      currentChannels =
          loginViewModel.liveTvDetailAllData[selectedCategory] ?? [];
      if (searchController.text.isNotEmpty) {
        currentChannels = currentChannels
            .where((c) => c.name
                .toLowerCase()
                .contains(searchController.text.toLowerCase()))
            .toList();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvoked: (didPop) async {
        // VLC player removed - no-op
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          title: Text(selectedCategory ?? "Live TV",
              style: const TextStyle(
                  color: Colors.white, fontFamily: 'youtubeSansBold')),
          actions: [
            if (currentChannels.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Center(
                    child: Text("${currentChannels.length} Channels",
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12))),
              )
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              bool isLandscape = constraints.maxWidth > constraints.maxHeight;
              if (isLandscape) {
                return Row(
                  children: [
                    _buildNavigationSidebar(),
                    _buildChannelList(flex: 3),
                    const VerticalDivider(width: 1, color: Colors.white12),
                    _buildPlayer(flex: 5),
                  ],
                );
              } else {
                return Column(
                  children: [
                    _buildPlayer(flex: 2),
                    const Divider(height: 1, color: Colors.white12),
                    _buildCategoryTabs(),
                    _buildChannelList(flex: 3),
                  ],
                );
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationSidebar() {
    return Container(
      width: 200,
      color: Colors.black26,
      child: ListView.builder(
        itemCount: loginViewModel.liveTvDetailAllData.keys.length,
        itemBuilder: (context, index) {
          String category =
              loginViewModel.liveTvDetailAllData.keys.elementAt(index);
          bool isSelected = category == selectedCategory;
          return ListTile(
            tileColor:
                isSelected ? AppColors.primaryColor.withOpacity(0.2) : null,
            title: Text(
              category,
              style: TextStyle(
                color: isSelected ? AppColors.primaryColor : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            onTap: () {
              setState(() {
                selectedCategory = category;
                _updateCurrentChannels();
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: 50,
      color: Colors.black12,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: loginViewModel.liveTvDetailAllData.keys.length,
        itemBuilder: (context, index) {
          String category =
              loginViewModel.liveTvDetailAllData.keys.elementAt(index);
          bool isSelected = category == selectedCategory;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (val) {
                setState(() {
                  selectedCategory = category;
                  _updateCurrentChannels();
                });
              },
              selectedColor: AppColors.primaryColor,
              labelStyle:
                  TextStyle(color: isSelected ? Colors.black : Colors.white),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChannelList({required int flex}) {
    return Expanded(
      flex: flex,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: searchController,
              onChanged: (val) => setState(() => _updateCurrentChannels()),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search Channels...",
                hintStyle: const TextStyle(color: Colors.white24, fontSize: 14),
                prefixIcon:
                    const Icon(Icons.search, color: Colors.white54, size: 20),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: Colors.white54, size: 20),
                        onPressed: () {
                          searchController.clear();
                          setState(() => _updateCurrentChannels());
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 20),
              itemCount:
                  FeedAdInserter.itemCountWithAds(currentChannels.length),
              itemBuilder: (context, index) {
                if (FeedAdInserter.isAdIndex(index)) {
                  return const NativeAdWidget(
                    height: 150,
                    placement: 'live_tv_split_list',
                  );
                }

                final int channelIndex = FeedAdInserter.contentIndexFor(index);
                if (channelIndex >= currentChannels.length)
                  return const SizedBox.shrink();

                var channel = currentChannels[channelIndex];
                bool isSelected = selectedChannelIndex == channelIndex;
                return Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryColor.withOpacity(0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 50,
                        height: 50,
                        color: Colors.white.withOpacity(0.1),
                        child: ImageCustomWidget(
                          url: channel.logo,
                          errorIcon: "live_tv_icon",
                          type: "Live Tv",
                          boxFit: BoxFit.contain,
                        ),
                      ),
                    ),
                    title: Text(channel.name,
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primaryColor
                              : Colors.white,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 14,
                        )),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text("Channel ID: ${channel.streamId}",
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 11)),
                    ),
                    onTap: () => _playChannel(channel, channelIndex),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayer({required int flex}) {
    return Expanded(
      flex: flex,
      child: GestureDetector(
        onTap: () {
          if (selectedChannelIndex != null && currentChannels.isNotEmpty) {
            _playChannel(
                currentChannels[selectedChannelIndex!], selectedChannelIndex!);
          }
        },
        child: Container(
          color: Colors.black,
          child: Builder(
            builder: (context) {
              var currentChannel = selectedChannelIndex != null
                  ? currentChannels[selectedChannelIndex!]
                  : null;
              var epgData = currentChannel != null
                  ? loginViewModel
                      .getEpgByChannelId(currentChannel.epgChannelId)
                  : null;

              return Stack(
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_circle_outline,
                              size: 64, color: Colors.white.withOpacity(0.5)),
                          const SizedBox(height: 16),
                          Text(
                            selectedChannelIndex == null
                                ? "Select a channel to play"
                                : "Tap to play in full screen",
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Gradient Overlay for readability
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.6),
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withOpacity(0.6),
                          ],
                          stops: const [0.0, 0.2, 0.8, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Top Buttons
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Row(
                      children: [
                        if (GetPlatform.isIOS)
                          const SizedBox(
                            width: 34,
                            height: 34,
                            child: NativeAirPlayButton(),
                          ),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.white),
                          onPressed: () {
                            if (currentChannel != null)
                              _playChannel(
                                  currentChannel, selectedChannelIndex!);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.aspect_ratio,
                              color: Colors.white),
                          onPressed: () {
                            videoPlayerViewModel.cycleAspectRatio();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.cast, color: Colors.white),
                          onPressed: () {
                            if (CastService.to.isCasting.value) {
                              videoPlayerViewModel.showCastControls(context);
                            } else {
                              CastService.to.showDeviceDialog(context);
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.picture_in_picture_alt,
                              color: Colors.white),
                          onPressed: () => _enablePiP(),
                        ),
                        IconButton(
                          icon: const Icon(Icons.layers, color: Colors.white),
                          onPressed: () {
                            Get.toNamed(Routes.multiScreenView,
                                arguments: ["multiScreen", ""]);
                          },
                        ),
                        IconButton(
                          icon:
                              const Icon(Icons.fullscreen, color: Colors.white),
                          onPressed: () {
                            if (selectedChannelIndex != null &&
                                currentChannel != null) {
                              var videoUrl = loginViewModel
                                          .userProfileInformation
                                          .value!
                                          .loginType !=
                                      "api"
                                  ? currentChannel.m3uPlayUrl
                                  : "${loginViewModel.userProfileInformation.value!.url}/${loginViewModel.userProfileInformation.value!.userName}/${loginViewModel.userProfileInformation.value!.password}/${currentChannel.streamId}";
                              Get.toNamed(Routes.videoPlayerView, arguments: [
                                videoUrl,
                                currentChannel.logo,
                                currentChannel.name,
                                "live tv",
                                selectedCategory,
                                selectedChannelIndex,
                              ]);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  // EPG Info
                  if (currentChannel != null)
                    Positioned(
                      bottom: 20,
                      left: 20,
                      right: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            currentChannel.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'youtubeSansBold'),
                          ),
                          const SizedBox(height: 4),
                          if (epgData != null) ...[
                            Text(
                              epgData.title ?? "No Program Information",
                              style: const TextStyle(
                                  color: AppColors.primaryColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600),
                            ),
                            if (epgData.start != null && epgData.stop != null)
                              Text(
                                "${epgData.start} - ${epgData.stop}",
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                          ] else
                            const Text("No EPG data available",
                                style: TextStyle(
                                    color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _playChannel(LiveTvDetailDataModel channel, int index) async {
    setState(() {
      selectedChannelIndex = index;
    });

    var videoUrl = loginViewModel.userProfileInformation.value!.loginType !=
            "api"
        ? channel.m3uPlayUrl
        : "${loginViewModel.userProfileInformation.value!.url}/${loginViewModel.userProfileInformation.value!.userName}/${loginViewModel.userProfileInformation.value!.password}/${channel.streamId}";

    // 🔴 Update Cast Media
    videoPlayerViewModel.setCurrentCastMedia(
      url: videoUrl,
      title: channel.name,
      thumbnail: channel.logo,
      referrer: channel.httpReferrer,
      userAgent: channel.httpUserAgent,
    );

    videoPlayerViewModel.configurePlayerContext(
      type: 'live tv',
      title: channel.name,
      thumbnail: channel.logo,
      currentUrl: videoUrl,
    );

    videoPlayerViewModel.initializeVideoPlayer(
      videoUrl: videoUrl,
      httpReferrer: channel.httpReferrer,
      httpUserAgent: channel.httpUserAgent,
    );

    Get.toNamed(Routes.videoPlayerView, arguments: [
      videoUrl,
      channel.logo,
      channel.name,
      "live tv",
      selectedCategory,
      index,
      channel.httpReferrer,
      channel.httpUserAgent,
    ]);
  }

  Future<void> _enablePiP() async {
    final SettingsViewModel settingsViewModel = Get.find();
    if (!settingsViewModel.enablePip.value) return;

    const platform = MethodChannel('pip_permission_channel');
    bool permission;
    try {
      final result = await platform.invokeMethod('checkPiPPermission');
      permission = result as bool;
    } on PlatformException catch (e) {
      debugPrint("Permission Error : ${e.toString()}");
      permission = false;
    }

    if (permission) {
      videoPlayerViewModel.visibleControls.value = false;
      FlPiP().enable(
        ios: const FlPiPiOSConfig(),
        android: const FlPiPAndroidConfig(aspectRatio: Rational.landscape()),
      );
    } else {
      // Direct intent to settings if permission is missing
      // (This matches the logic in BottomWidget)
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}
