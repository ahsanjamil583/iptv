import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/view_models/favorite_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../view_models/video_player_view_model.dart';

import '../../../app_constant.dart';
import '../../../models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import '../../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../models/recently_watched_model.dart';
import '../../../routes/app_pages.dart';

class LiveTvListViewWidget extends StatefulWidget {
  const LiveTvListViewWidget({super.key});

  @override
  State<LiveTvListViewWidget> createState() => _LiveTvListViewWidgetState();
}

class _LiveTvListViewWidgetState extends State<LiveTvListViewWidget> {
  final LoginViewModel loginViewModel = Get.find();
  final FavoriteViewModel favoriteViewModel = Get.find();
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _searchQuery = '';
  List<String> _cachedKeys = [];
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  // Flattened channel list for grid view
  List<_ChannelEntry> _filteredChannels = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _listen(loginViewModel.gotLiveTvData, (_) => _rebuildFilteredList());
    _listen(loginViewModel.gettingLiveTvData, (_) {});
    // Defer initial build to avoid jank
    WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildFilteredList());
  }

  void _listen(dynamic rx, void Function(dynamic value) onData) {
    _subscriptions.add(rx.listen((value) {
      if (!mounted) {
        return;
      }
      onData(value);
      setState(() {});
    }));
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.dispose();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  void _onSearchChanged() {
    final q = _searchController.text.trim().toLowerCase();
    if (q != _searchQuery) {
      _searchQuery = q;
      _rebuildFilteredList();
    }
  }

  void _rebuildFilteredList() {
    final allData = loginViewModel.liveTvDetailAllData;
    if (allData.isEmpty) {
      setState(() {
        _cachedKeys = [];
        _filteredChannels = [];
      });
      return;
    }

    // Filter out 'All' category to prevent duplicate All buttons
    _cachedKeys = allData.keys.where((k) => k.toLowerCase() != 'all').toList();

    final List<_ChannelEntry> result = [];
    for (final key in _cachedKeys) {
      final channels = allData[key];
      if (channels == null) continue;
      for (int i = 0; i < channels.length; i++) {
        final ch = channels[i];
        if (_searchQuery.isNotEmpty) {
          final name = (ch.name ?? '').toLowerCase();
          if (!name.contains(_searchQuery)) continue;
        }
        result.add(_ChannelEntry(category: key, index: i, channel: ch));
      }
    }

    setState(() => _filteredChannels = result);
  }

  Future<void> _onRefresh() async {
    if (loginViewModel.userProfileInformation.value!.loginType == "api") {
      await loginViewModel.getLiveTvDetailData(
        url: loginViewModel.userProfileInformation.value!.url,
        userName: loginViewModel.userProfileInformation.value!.userName,
        password: loginViewModel.userProfileInformation.value!.password,
        type: 'notFirstTime',
      );
      await loginViewModel.getEpgDetailData(
        url: loginViewModel.userProfileInformation.value!.url,
        userName: loginViewModel.userProfileInformation.value!.userName,
        password: loginViewModel.userProfileInformation.value!.password,
        type: 'notFirstTime',
      );
    } else {
      loginViewModel.getAllFilesFromStorageIsolates(
        response: loginViewModel.userProfileInformation.value!.m3uResponse,
        type: "notFirstTime",
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loginViewModel.liveTvDetailAllData.keys.length != _cachedKeys.length) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _rebuildFilteredList());
    }

    if (loginViewModel.liveTvDetailAllData.isEmpty) {
      return Center(
        child: loginViewModel.gettingLiveTvData.value
            ? const CircularProgressIndicator(color: AppColors.primaryColor)
            : _noDataWidget(),
      );
    }

    return Column(
      children: [
        _buildSearchBar(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primaryColor,
            backgroundColor: AppColors.darkGreyColor,
            onRefresh: _onRefresh,
            child: _searchQuery.isNotEmpty
                ? _buildSearchResults()
                : _buildCategorySectionsHome(),
          ),
        ),
      ],
    );
  }

  // --- Search Bar ---
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: SizedBox(
        height: 40,
        child: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Search channels...',
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.4), fontSize: 14),
            prefixIcon: Icon(Icons.search,
                color: Colors.white.withValues(alpha: 0.5), size: 20),
            suffixIcon: _searchQuery.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      FocusScope.of(context).unfocus();
                    },
                    child: Icon(Icons.close,
                        color: Colors.white.withValues(alpha: 0.5), size: 18),
                  )
                : null,
            filled: true,
            fillColor: AppColors.darkGreyColor,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.75,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _filteredChannels.length,
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemBuilder: (context, i) {
        final entry = _filteredChannels[i];
        return _ChannelCard(
          entry: entry,
          loginViewModel: loginViewModel,
          favoriteViewModel: favoriteViewModel,
          onTap: () => _playChannel(entry),
          onFavoriteTap: () => _toggleFavorite(entry),
        );
      },
    );
  }

  Widget _buildCategorySectionsHome() {
    final recentEntries = _getRecentEntries();

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      children: [
        if (recentEntries.isNotEmpty)
          _buildSection(
            title: 'Recently Watched',
            entries: recentEntries,
            showSeeAll: false,
          ),
        ..._cachedKeys.map((key) {
          final channels = loginViewModel.liveTvDetailAllData[key] ?? const [];
          final entries = List<_ChannelEntry>.generate(
            channels.length.clamp(0, 12),
            (index) => _ChannelEntry(
              category: key,
              index: index,
              channel: channels[index],
            ),
          );

          if (entries.isEmpty) {
            return const SizedBox.shrink();
          }

          return _buildSection(
            title: key,
            entries: entries,
            seeAllCategory: key,
          );
        }),
      ],
    );
  }

  List<_ChannelEntry> _getRecentEntries() {
    final box =
        Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
    final currentUser = loginViewModel.userProfileInformation.value?.userName;
    if (currentUser == null || currentUser.isEmpty) {
      return const [];
    }

    final userIndex =
        box.values.toList().indexWhere((m) => m.name == currentUser);
    if (userIndex < 0) {
      return const [];
    }

    final recentList = box.getAt(userIndex)?.recentlyModelData ?? const [];
    final List<_ChannelEntry> entries = [];

    for (final item in recentList) {
      final channelList = loginViewModel.liveTvDetailAllData[item.key];
      if (channelList == null ||
          item.index < 0 ||
          item.index >= channelList.length) {
        continue;
      }
      entries.add(
        _ChannelEntry(
          category: item.key,
          index: item.index,
          channel: channelList[item.index],
        ),
      );
      if (entries.length >= 10) {
        break;
      }
    }

    return entries;
  }

  Widget _buildSection({
    required String title,
    required List<_ChannelEntry> entries,
    bool showSeeAll = true,
    String? seeAllCategory,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontFamily: 'youtubeSansBold',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showSeeAll && seeAllCategory != null)
                GestureDetector(
                  onTap: () => Get.toNamed(
                    Routes.seeAllLiveTvView,
                    arguments: [seeAllCategory],
                  ),
                  child: Text(
                    'See All',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 190,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return Padding(
                  padding: EdgeInsets.only(
                      right: index == entries.length - 1 ? 0 : 12),
                  child: SizedBox(
                    width: 128,
                    child: _ChannelCard(
                      entry: entry,
                      loginViewModel: loginViewModel,
                      favoriteViewModel: favoriteViewModel,
                      onTap: () => _playChannel(entry),
                      onFavoriteTap: () => _toggleFavorite(entry),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- No Data Widget ---
  Widget _noDataWidget() {
    return GestureDetector(
      onTap: () {
        loginViewModel.gotLiveTvData.value = false;
        _onRefresh();
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset("assets/icons/empty_icon.svg"),
          const SizedBox(height: 10),
          const Text(
            "Tap to reload",
            style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSansSemiBold',
            ),
          ),
        ],
      ),
    );
  }

  // --- Play Channel ---
  void _playChannel(_ChannelEntry entry) {
    final ch = entry.channel;

    final videoUrl = loginViewModel.buildStreamUrl(
      streamId: ch.streamId,
      m3uPlayUrl: ch.m3uPlayUrl,
      streamType: "live tv",
    );

    videoPlayerViewModel.setCurrentCastMedia(
      url: videoUrl,
      title: ch.name ?? '',
      thumbnail: ch.logo ?? '',
      referrer: ch.httpReferrer,
      userAgent: ch.httpUserAgent,
    );

    videoPlayerViewModel.configurePlayerContext(
      type: 'live tv',
      title: ch.name ?? '',
      thumbnail: ch.logo ?? '',
      currentUrl: videoUrl,
    );

    _saveToRecentlyWatched(entry.category, entry.index);

    Get.toNamed(Routes.videoPlayerView, arguments: [
      videoUrl,
      ch.logo,
      ch.name,
      "live tv",
      entry.category,
      entry.index,
      ch.httpReferrer,
      ch.httpUserAgent,
    ]);
  }

  // --- Toggle Favorite ---
  void _toggleFavorite(_ChannelEntry entry) {
    final ch = entry.channel;
    final box = Hive.box<ProfileFavoriteModel>("favoriteLiveTv");
    final profileName = loginViewModel.userProfileInformation.value!.name;
    final profileIndex = box.keys.toList().indexOf(profileName);
    bool isFav = false;
    if (profileIndex >= 0) {
      final data = box.values.toList()[profileIndex];
      isFav = data.favoriteModelData.any((e) => e.name == ch.name);
    }
    favoriteViewModel.addOrRemoveFromFavorites(
      key: entry.category,
      index: entry.index,
      name: ch.name,
      type: 'live tv',
      dataType: 'favoriteLiveTv',
      context: context,
      action: isFav ? "Remove" : "Add",
    );
  }

  // --- Save Recently Watched ---
  void _saveToRecentlyWatched(String keyValue, int index) async {
    final box =
        Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv);
    final liveTv = loginViewModel.liveTvDetailAllData[keyValue]![index];
    final currentUser = loginViewModel.userProfileInformation.value!.userName;

    final newFavorite = FavoriteModel(
      key: keyValue,
      index: index,
      type: "livetv",
      name: liveTv.name,
    );

    int userIndex =
        box.values.toList().indexWhere((m) => m.name == currentUser);
    if (userIndex >= 0) {
      RecentlyWatchedModel existing = box.getAt(userIndex)!;
      final updatedList = List<FavoriteModel>.from(existing.recentlyModelData)
        ..removeWhere((m) => m.name == liveTv.name)
        ..insert(0, newFavorite);
      if (updatedList.length > 10)
        updatedList.removeRange(10, updatedList.length);
      await box.putAt(
          userIndex,
          RecentlyWatchedModel(
              name: currentUser, recentlyModelData: updatedList));
    } else {
      await box.add(RecentlyWatchedModel(
          name: currentUser, recentlyModelData: [newFavorite]));
    }
  }
}

// --- Channel Entry helper ---
class _ChannelEntry {
  final String category;
  final int index;
  final LiveTvDetailDataModel channel;
  const _ChannelEntry(
      {required this.category, required this.index, required this.channel});
}

// --- Optimized Channel Card (StatelessWidget for performance) ---
class _ChannelCard extends StatelessWidget {
  final _ChannelEntry entry;
  final LoginViewModel loginViewModel;
  final FavoriteViewModel favoriteViewModel;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;

  const _ChannelCard({
    required this.entry,
    required this.loginViewModel,
    required this.favoriteViewModel,
    required this.onTap,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    final ch = entry.channel;
    final epgInfo = loginViewModel.getEpgByChannelId(ch.epgChannelId);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.darkGreyColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10, width: 0.5),
        ),
        child: Column(
          children: [
            // Channel logo
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  // Logo
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(12)),
                    ),
                    child: _buildLogo(ch.logo),
                  ),
                  // LIVE badge
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 7,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  // Favorite button
                  Positioned(
                    top: 2,
                    right: 2,
                    child: ValueListenableBuilder(
                      valueListenable:
                          Hive.box<ProfileFavoriteModel>("favoriteLiveTv")
                              .listenable(),
                      builder: (context, box, _) {
                        bool isFav = false;
                        final profileName =
                            loginViewModel.userProfileInformation.value?.name;
                        if (profileName != null) {
                          final profileIndex =
                              box.keys.toList().indexOf(profileName);
                          if (profileIndex >= 0) {
                            isFav = box.values
                                .toList()[profileIndex]
                                .favoriteModelData
                                .any((e) => e.name == ch.name);
                          }
                        }
                        return GestureDetector(
                          onTap: onFavoriteTap,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black38,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color:
                                  isFav ? AppColors.primaryColor : Colors.white,
                              size: 16,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            // Channel name + EPG
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ch.name ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontFamily: 'youtubeSansSemiBold',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (epgInfo != null && epgInfo.title != null)
                      Text(
                        epgInfo.title!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 9,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      )
                    else
                      Text(
                        entry.category,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 9,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo(String? logoUrl) {
    if (logoUrl == null || logoUrl.isEmpty) {
      return Center(
        child: SvgPicture.asset("assets/icons/live_tv_icon.svg", width: 28),
      );
    }
    return CachedNetworkImage(
      imageUrl: logoUrl,
      fit: BoxFit.contain,
      placeholder: (_, __) => const Center(
        child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 1.5, color: AppColors.greyColor)),
      ),
      errorWidget: (_, __, ___) => Center(
        child: SvgPicture.asset("assets/icons/live_tv_icon.svg", width: 28),
      ),
    );
  }
}
