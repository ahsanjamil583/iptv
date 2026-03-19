import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:quick_iptv_player/app_constant.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';

import '../../../app_lovin_ads/interstitial_ad_manager.dart';
import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../components/title_custom_text_widget.dart';
import '../../../models/custom_models/detail_data_models/movies_series_detail_data_model.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../models/recently_watched_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../src/strings/strings.dart';
import '../../../view_models/login_view_model.dart';

import '../../movie_detail_views/widgets/top_widget.dart';

class MoviesListViewWidget extends StatefulWidget {
  const MoviesListViewWidget({super.key});

  @override
  State<MoviesListViewWidget> createState() => _MoviesListViewWidgetState();
}

class _MoviesListViewWidgetState extends State<MoviesListViewWidget>
    with SingleTickerProviderStateMixin {
  LoginViewModel loginViewModel = Get.find();

  SearchViewModel searchViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return CustomRefreshIndicator(
          onRefresh: () => Future.delayed(const Duration(seconds: 2), () {
                loginViewModel.getMoviesDetailData(
                  url: loginViewModel.userProfileInformation.value!.url,
                  userName:
                      loginViewModel.userProfileInformation.value!.userName,
                  password:
                      loginViewModel.userProfileInformation.value!.password,
                  type: "notFirstTime",
                );
              }),
          builder: (BuildContext context, Widget child,
              IndicatorController controller) {
            return Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                if (!controller.isIdle && !controller.isLoading)
                  Positioned(
                    top: 30.0 * controller.value,
                    child: Row(
                      children: [
                        Transform.rotate(
                            angle: controller.value * 2.1,
                            child: const Icon(Icons.arrow_downward,
                                color: AppColors.whiteColor)),
                        const SizedBox(width: 6.0),
                        Text(
                            controller.value < 1.0
                                ? "Pull to refresh"
                                : "Release to refresh",
                            style:
                                const TextStyle(color: AppColors.whiteColor)),
                      ],
                    ),
                  ),
                if (controller.isLoading)
                  Positioned(
                    top: 35.0 * controller.value,
                    child: SizedBox(
                      height: 30,
                      width: 30,
                      child: CircularProgressIndicator(
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ),
                Transform.translate(
                  offset: Offset(0, 60.0 * controller.value),
                  child: child,
                ),
              ],
            );
          },
          child: loginViewModel.moviesDetailAllData.isEmpty
              ? CustomScrollView(
                  slivers: <Widget>[
                    SliverFillRemaining(
                      child: Center(
                        child: loginViewModel.gettingMoviesData.value
                            ? const Text(
                                "Loading...",
                                style: TextStyle(
                                    color: AppColors.greyColor,
                                    fontSize: 14,
                                    fontFamily: 'youtubeSansSemiBold'),
                              )
                            : noDataFoundWidget(),
                      ),
                    ),
                  ],
                )
              : CustomScrollView(
                  slivers: [
                    ValueListenableBuilder(
                      valueListenable: Hive.box<RecentlyWatchedModel>(
                              AppConstant.recentlyWatchedMovies)
                          .listenable(),
                      builder: (context, box, _) {
                        final currentUser = loginViewModel
                            .userProfileInformation.value!.userName;

                        final userIndex =
                            box.values.toList().indexWhere(
                                  (model) => model.name == currentUser,
                                );

                        if (userIndex == -1) {
                          return const SliverToBoxAdapter(child: SizedBox.shrink());
                        }
                        final userWatched = box.getAt(userIndex);
                        final recentlyWatchedList =
                            userWatched?.recentlyModelData ?? [];

                        // Hide entire section if no watch history
                        if (recentlyWatchedList.isEmpty) {
                          return const SliverToBoxAdapter(child: SizedBox.shrink());
                        }

                        return SliverToBoxAdapter(
                          child: SizedBox(
                            height: 200,
                            child: Column(
                              children: [
                                TitleCustomTextWidget(
                                  title: "Recently Watched movies",
                                ),
                                const SizedBox(height: 4.0),
                                Expanded(
                                  child: ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    scrollDirection: Axis.horizontal,
                                    itemCount: recentlyWatchedList.length,
                                    itemBuilder: (context, index) {
                                      final item = recentlyWatchedList[index];
                                      MoviesSeriesDetailDataModel? movie;
                                      for (var entry in loginViewModel
                                          .moviesDetailAllData.entries) {
                                        try {
                                          movie = entry.value.firstWhere(
                                              (m) => m.name == item.name);
                                          break;
                                        } catch (_) {}
                                      }
                                      if (movie == null)
                                        return const SizedBox.shrink();
                                      return Row(
                                        children: [
                                          cardWidget(
                                            isFavorite: false,
                                            logoUrl: movie.logo.toString(),
                                            keyValue: item.key,
                                            index: item.index,
                                            name: movie.name.toString(),
                                            onTap: () {
                                              Get.toNamed(Routes.movieDetailView,
                                                  arguments: [
                                                    item.key,
                                                    item.index
                                                  ]);
                                            },
                                          ),
                                          const SizedBox(width: 10.0),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10.0, horizontal: 8.0),
                      sliver: SliverList.builder(
                        itemCount: loginViewModel.moviesDetailAllData.length,
                        itemBuilder: (context, index) {
                          String? movieKey;
                          movieKey = loginViewModel.moviesDetailAllData.keys
                              .elementAt(index);
                          return SizedBox(
                            height: 200,
                            child: Column(
                              children: [
                                TitleCustomTextWidget(
                                  title: movieKey,
                                  subTitle: AppStrings.seeAll(context),
                                  onTapSubTitle: () {
                                    searchViewModel.searchDataType.value = '';
                                    searchViewModel.searchTextEditingController!
                                        .clear();
                                    searchViewModel.searchedData.clear();
                                    FocusScope.of(context).unfocus();
                                    Get.toNamed(Routes.seeAllMoviesView,
                                        arguments: [movieKey]);
                                  },
                                ),
                                const SizedBox(height: 4.0),
                                Expanded(
                                  child: ValueListenableBuilder(
                                    valueListenable:
                                        Hive.box<ProfileFavoriteModel>(
                                                "favoriteMovies")
                                            .listenable(),
                                    builder: (context, item, _) {
                                      return ListView.builder(
                                        physics: const BouncingScrollPhysics(),
                                        scrollDirection: Axis.horizontal,
                                        itemCount: loginViewModel
                                                    .moviesDetailAllData[
                                                        movieKey]!
                                                    .length >
                                                10
                                            ? 10
                                            : loginViewModel
                                                .moviesDetailAllData[movieKey]!
                                                .length,
                                        itemBuilder: (context, index) {
                                          var isFavorite = false;
                                          var profileIndex = item.keys
                                              .toList()
                                              .indexOf(loginViewModel
                                                  .userProfileInformation
                                                  .value!
                                                  .name);
                                          if (profileIndex >= 0) {
                                            ProfileFavoriteModel
                                                profileFavoriteModelData = item
                                                    .values
                                                    .toList()[profileIndex];

                                            var ind = profileFavoriteModelData
                                                .favoriteModelData
                                                .indexWhere((element) =>
                                                    element.name ==
                                                    loginViewModel
                                                        .moviesDetailAllData[
                                                            movieKey]![index]
                                                        .name);
                                            isFavorite = ind >= 0;
                                          }

                                          return Row(
                                            children: [
                                              cardWidget(
                                                  isFavorite: isFavorite,
                                                  logoUrl: loginViewModel
                                                      .moviesDetailAllData[
                                                          movieKey]![index]
                                                      .logo
                                                      .toString(),
                                                  keyValue: movieKey,
                                                  index: index,
                                                  name: loginViewModel
                                                      .moviesDetailAllData[
                                                          movieKey]![index]
                                                      .name
                                                      .toString(),
                                                  onTap: () {
                                                    ///Place admob here
                                                    Get.toNamed(
                                                        Routes.movieDetailView,
                                                        arguments: [
                                                          movieKey,
                                                          index
                                                        ]);

                                                  }),
                                              const SizedBox(width: 10.0),
                                            ],
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ));
    });
  }

  Widget noDataFoundWidget() {
    return InkWell(
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onTap: () {
        loginViewModel.gotMoviesData.value = false;
        loginViewModel.getMoviesDetailData(
            url: loginViewModel.userProfileInformation.value!.url,
            userName: loginViewModel.userProfileInformation.value!.userName,
            password: loginViewModel.userProfileInformation.value!.password,
            type: "firstTime");
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset("assets/icons/empty_icon.svg"),
          const SizedBox(
            height: 10.0,
          ),
          //const Text("No Data Found",style: TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),),
          const Text(
            "Tap to reload",
            style: TextStyle(
                color: AppColors.greyColor,
                fontSize: 14,
                fontFamily: 'youtubeSansSemiBold'),
          ),
        ],
      ),
    );
  }

  Widget cardWidget({onTap, logoUrl, keyValue, index, name, isFavorite}) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: SizedBox(
        width: 110,
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  SizedBox(
                    width: 110,
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(16.0),
                        child: ImageCustomWidget(
                          url: logoUrl,
                          errorIcon: "series_icon",
                          boxFit: BoxFit.cover,
                        )),
                  ),
                  Positioned(
                    top: 5.0,
                    right: 10.0,
                    child: SmallButtonCustomWidget(
                      icon: isFavorite!
                          ? 'favorite_small_filled_icon'
                          : 'favorite_small_icon',
                      height: 30.0,
                      addBg: true,
                      bgColor: AppColors.whiteColor.withOpacity(0.2),
                      width: 30.0,
                      iconColor: isFavorite!
                          ? AppColors.primaryColor
                          : AppColors.whiteColor,
                      onTap: () {
                        favoriteViewModel.addOrRemoveFromFavorites(
                            key: keyValue,
                            index: index!,
                            name: loginViewModel
                                .seriesDetailAllData[keyValue]![index].name,
                            type: 'series',
                            dataType: 'favoriteSeries',
                            context: context,
                            action: isFavorite! ? "Remove" : "Add");
                      },
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(
              height: 10.0,
            ),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.whiteColor,
                    fontFamily: 'youtubeSansSemiBold')),
          ],
        ),
      ),
    );
  }
}
