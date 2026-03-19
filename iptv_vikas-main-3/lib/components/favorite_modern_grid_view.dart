import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/components/image_custom_widget.dart';
import 'package:quick_iptv_player/components/native_ad_widget.dart';
import 'package:quick_iptv_player/components/small_button_custom_widget.dart';
import 'package:quick_iptv_player/core/feed_ad_inserter.dart';
import 'package:quick_iptv_player/models/custom_models/favorites_data_models/favorite_model.dart';
import 'package:quick_iptv_player/models/custom_models/favorites_data_models/profile_favorite_model.dart';
import 'package:quick_iptv_player/services/ad_service.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/routes/app_pages.dart';
import 'package:flutter_svg/svg.dart';
import 'package:quick_iptv_player/view_models/favorite_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/premium_view_model.dart';

class FavoriteModernGridView extends StatelessWidget {
  final String type; // 'movies', 'series', 'live'
  final String favoriteBox;

  const FavoriteModernGridView({
    super.key,
    required this.type,
    required this.favoriteBox,
  });

  @override
  Widget build(BuildContext context) {
    final LoginViewModel loginViewModel = Get.find();
    final FavoriteViewModel favoriteViewModel = Get.find();
    final PremiumViewModel premiumViewModel = Get.find();

    return Expanded(
      child: ValueListenableBuilder(
        valueListenable:
            Hive.box<ProfileFavoriteModel>(favoriteBox).listenable(),
        builder: (context, box, _) {
          var profileIndex = box.keys
              .toList()
              .indexOf(loginViewModel.userProfileInformation.value!.name);
          ProfileFavoriteModel profileFavoriteModel = profileIndex == -1
              ? ProfileFavoriteModel(name: "", favoriteModelData: [])
              : box.values.toList()[profileIndex];

          List<FavoriteModel> favorites =
              profileFavoriteModel.favoriteModelData;

          if (favorites.isEmpty) {
            return _buildEmptyState();
          }

          const int adsInterval = 8;
          final bool adsEnabled = !premiumViewModel.removeAds.value;
          final int itemCount = FeedAdInserter.itemCountWithAds(
            favorites.length,
            interval: adsInterval,
            adsEnabled: adsEnabled,
          );

          return GridView.builder(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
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
                  placement: 'favorites_grid',
                );
              }

              final int actualIndex = FeedAdInserter.contentIndexFor(
                index,
                interval: adsInterval,
                adsEnabled: adsEnabled,
              );
              if (actualIndex >= favorites.length)
                return const SizedBox.shrink();

              var fav = favorites[actualIndex];
              return _buildFavoriteCard(
                  context, fav, loginViewModel, favoriteViewModel);
            },
          );
        },
      ),
    );
  }

  Widget _buildFavoriteCard(BuildContext context, FavoriteModel fav,
      LoginViewModel loginViewModel, FavoriteViewModel favoriteViewModel) {
    var content;
    String errorIcon = "movies_icon";
    String route = Routes.movieDetailView;

    try {
      if (type == 'movies') {
        content = loginViewModel.moviesDetailAllData[fav.key]![fav.index];
        errorIcon = "movies_icon";
        route = Routes.movieDetailView;
      } else if (type == 'series') {
        content = loginViewModel.seriesDetailAllData[fav.key]![fav.index];
        errorIcon = "series_icon";
        route = Routes.seriesDetailView;
      } else {
        // Handle Live TV favorites if needed, usually they are lists though
        return const SizedBox.shrink();
      }
    } catch (e) {
      return const SizedBox
          .shrink(); // Item might have been removed or index shifted
    }

    return InkWell(
      onTap: () {
        AdService.to.maybeShowInterstitial(
          placement: '${type}_favorites_open_detail',
          onContinue: () {
            Get.toNamed(route, arguments: [fav.key, fav.index]);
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
                      url: content.logo.toString(),
                      errorIcon: errorIcon,
                      boxFit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: SmallButtonCustomWidget(
                    icon: 'favorite_small_filled_icon',
                    height: 28.0,
                    width: 28.0,
                    addBg: true,
                    bgColor: Colors.black45,
                    iconColor: AppColors.primaryColor,
                    onTap: () {
                      favoriteViewModel.addOrRemoveFromFavorites(
                          key: fav.key,
                          index: fav.index,
                          name: content.name,
                          type: type,
                          dataType: favoriteBox,
                          context: context,
                          action: "Remove");
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            content.name,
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset("assets/icons/empty_icon.svg",
              width: 80, color: Colors.white10),
          const SizedBox(height: 16),
          const Text(
            "No favorites yet",
            style: TextStyle(color: Colors.white24, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
