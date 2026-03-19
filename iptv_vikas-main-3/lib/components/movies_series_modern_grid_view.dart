import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/components/image_custom_widget.dart';
import 'package:quick_iptv_player/components/native_ad_widget.dart';
import 'package:quick_iptv_player/components/small_button_custom_widget.dart';
import 'package:quick_iptv_player/core/feed_ad_inserter.dart';
import 'package:quick_iptv_player/models/custom_models/favorites_data_models/profile_favorite_model.dart';
import 'package:quick_iptv_player/view_models/favorite_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/premium_view_model.dart';
import 'package:quick_iptv_player/services/ad_service.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/routes/app_pages.dart';

class MoviesSeriesModernGridView extends StatefulWidget {
  final String categoryKey;
  final String type; // 'movies' or 'series'
  final List items;

  const MoviesSeriesModernGridView({
    super.key,
    required this.categoryKey,
    required this.type,
    required this.items,
  });

  @override
  State<MoviesSeriesModernGridView> createState() =>
      _MoviesSeriesModernGridViewState();
}

class _MoviesSeriesModernGridViewState
    extends State<MoviesSeriesModernGridView> {
  final LoginViewModel loginViewModel = Get.find();
  final FavoriteViewModel favoriteViewModel = Get.find();
  final PremiumViewModel premiumViewModel = Get.find();

  final TextEditingController _searchController = TextEditingController();
  final RxList _filteredItems = [].obs;

  @override
  void initState() {
    super.initState();
    _filteredItems.assignAll(widget.items);
  }

  void _onSearch(String query) {
    if (query.isEmpty) {
      _filteredItems.assignAll(widget.items);
    } else {
      _filteredItems.assignAll(widget.items
          .where(
              (item) => item.name.toLowerCase().contains(query.toLowerCase()))
          .toList());
    }
  }

  @override
  Widget build(BuildContext context) {
    String favoriteBox =
        widget.type == 'movies' ? "favoriteMovies" : "favoriteSeries";

    return Column(
      children: [
        _buildSearchBar(),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable:
                Hive.box<ProfileFavoriteModel>(favoriteBox).listenable(),
            builder: (context, item, _) {
              return Obx(() {
                if (_filteredItems.isEmpty) {
                  return _buildNoData();
                }

                const int adsInterval = 8;
                final bool adsEnabled = !premiumViewModel.removeAds.value;
                final int itemCount = FeedAdInserter.itemCountWithAds(
                  _filteredItems.length,
                  interval: adsInterval,
                  adsEnabled: adsEnabled,
                );

                return GridView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 10.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 16.0,
                    childAspectRatio: 0.6,
                    crossAxisSpacing: 16.0,
                  ),
                  itemCount: itemCount,
                  itemBuilder: (context, index) {
                    if (FeedAdInserter.isAdIndex(
                      index,
                      interval: adsInterval,
                      adsEnabled: adsEnabled,
                    )) {
                      return const NativeAdWidget(
                        height: 150,
                        placement: 'movies_series_grid',
                      );
                    }

                    final int actualIndex = FeedAdInserter.contentIndexFor(
                      index,
                      interval: adsInterval,
                      adsEnabled: adsEnabled,
                    );
                    if (actualIndex >= _filteredItems.length)
                      return const SizedBox.shrink();

                    var content = _filteredItems[actualIndex];
                    bool isFavorite = _checkIfFavorite(item, content.name);

                    return _buildCard(content, actualIndex, isFavorite);
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }

  bool _checkIfFavorite(Box<ProfileFavoriteModel> box, String name) {
    var profileIndex = box.keys
        .toList()
        .indexOf(loginViewModel.userProfileInformation.value!.name);
    if (profileIndex >= 0) {
      ProfileFavoriteModel profileFavoriteModelData =
          box.values.toList()[profileIndex];
      return profileFavoriteModelData.favoriteModelData
          .any((element) => element.name == name);
    }
    return false;
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      margin: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(30.0),
        border: Border.all(color: Colors.white10),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearch,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: "Search in ${widget.categoryKey}...",
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon:
                      const Icon(Icons.clear, color: Colors.white54, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _onSearch("");
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildCard(var item, int index, bool isFavorite) {
    return InkWell(
      onTap: () {
        AdService.to.maybeShowInterstitial(
          placement: '${widget.type}_grid_open_detail',
          onContinue: () {
            if (widget.type == 'movies') {
              Get.toNamed(
                Routes.movieDetailView,
                arguments: [widget.categoryKey, index],
              );
            } else {
              Get.toNamed(
                Routes.seriesDetailView,
                arguments: [widget.categoryKey, index],
              );
            }
          },
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.0),
                    child: ImageCustomWidget(
                      url: item.logo.toString(),
                      errorIcon: widget.type == 'movies'
                          ? "movies_icon"
                          : "series_icon",
                      boxFit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: SmallButtonCustomWidget(
                    icon: isFavorite
                        ? 'favorite_small_filled_icon'
                        : 'favorite_small_icon',
                    height: 28.0,
                    width: 28.0,
                    addBg: true,
                    bgColor: Colors.black45,
                    iconColor:
                        isFavorite ? AppColors.primaryColor : Colors.white,
                    onTap: () {
                      favoriteViewModel.addOrRemoveFromFavorites(
                          key: widget.categoryKey,
                          index: index,
                          name: item.name,
                          type: widget.type,
                          dataType: widget.type == 'movies'
                              ? 'favoriteMovies'
                              : 'favoriteSeries',
                          context: context,
                          action: isFavorite ? "Remove" : "Add");
                    },
                  ),
                ),
                // Glassy overlay for title on card if wanted, but standard keeps it below
              ],
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontFamily: 'youtubeSansSemiBold'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoData() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off,
              size: 64, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          const Text(
            "No matching results found",
            style: TextStyle(color: Colors.white38, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
