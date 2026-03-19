import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:quick_iptv_player/app_constant.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../components/button_custom_widget.dart';
import '../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../routes/app_pages.dart';
import '../../src/colors/colors.dart';
import '../../view_models/detail_view_model.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../models/recently_watched_model.dart';
import 'widgets/movie_cast_widget.dart';
import 'widgets/movie_details_widget.dart';
import 'widgets/top_widget.dart';
import 'widgets/you_may_also_like_widget.dart';

class MovieDetailView extends StatefulWidget {
  const MovieDetailView({super.key});

  @override
  State<MovieDetailView> createState() => _MovieDetailViewState();
}

class _MovieDetailViewState extends State<MovieDetailView> {
  LoginViewModel loginViewModel = Get.find();

  DetailViewModel detailViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  var arguments = Get.arguments;

  @override
  void initState() {
    // TODO: implement initState
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'movie_detail_screen');
    getDetail();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SizedBox(
          height: Get.size.height,
          width: Get.size.width,
          child: OrientationBuilder(
            builder: (context, orientation) {
              if (orientation == Orientation.landscape) {
                final screenWidth = MediaQuery.of(context).size.width;
                final posterWidth = (screenWidth * 0.34).clamp(280.0, 440.0);

                return Row(
                  children: [
                    SizedBox(
                      width: posterWidth,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
                        child: TopWidget(
                          keyValue: arguments[0],
                          index: arguments[1],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
                        child: _buildReactiveContent(),
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  TopWidget(
                    keyValue: arguments[0],
                    index: arguments[1],
                  ),
                  Expanded(child: _buildReactiveContent()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildReactiveContent() {
    return Obx(() {
      if (loginViewModel.movieHaveData.value == 0) {
        return const Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryColor,
          ),
        );
      }

      if (loginViewModel.movieHaveData.value == 2) {
        return noDataFoundWidget();
      }

      return contentWidget();
    });
  }

  Widget noDataFoundWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(
          height: 10.0,
        ),
        const Text(
          "No Data Found!",
          style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSansSemiBold'),
        ),
      ],
    );
  }

  Widget contentWidget() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape =
            MediaQuery.orientationOf(context) == Orientation.landscape;
        final horizontalPadding = isLandscape ? 20.0 : 16.0;

        return Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 10.0,
              horizontalPadding, isLandscape ? 16.0 : 8.0),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    if (isLandscape)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          loginViewModel
                              .moviesDetailAllData[arguments[0]]![arguments[1]]
                              .name,
                          style: const TextStyle(
                            color: AppColors.whiteColor,
                            fontSize: 28,
                            fontFamily: 'youtubeSansBold',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isLandscape ? 360.0 : double.infinity,
                        ),
                        child: ButtonCustomWidget(
                          height: 50.0,
                          title: "Watch Now",
                          buttonColor: AppColors.primaryColor,
                          onTap: () {
                            var movie = loginViewModel.moviesDetailAllData[
                                arguments[0]]![arguments[1]];
                            List<String> videoUrls =
                                loginViewModel.buildMovieStreamUrls(
                              streamId: movie.streamId,
                              extension: movie.extension,
                            );
                            var logoUrl = loginViewModel
                                        .moviesDetailAllData[arguments[0]] ==
                                    null
                                ? ""
                                : loginViewModel
                                    .moviesDetailAllData[arguments[0]]![
                                        arguments[1]]
                                    .logo
                                    .toString();
                            var name = loginViewModel
                                .moviesDetailAllData[arguments[0]]![
                                    arguments[1]]
                                .name;

                            onMovieTap(arguments[0], arguments[1]);
                            Get.toNamed(Routes.videoPlayerView, arguments: [
                              videoUrls.first,
                              logoUrl,
                              name,
                              "movies",
                              arguments[0],
                              arguments[1],
                              videoUrls,
                            ]);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24.0),
                    MovieDetailsWidget(
                      keyValue: arguments[0],
                      index: arguments[1],
                    ),
                    const SizedBox(height: 16.0),
                    MovieCastWidget(
                      keyValue: arguments[0],
                      indexValue: arguments[1],
                    ),
                    YouMayAlsoLikeWidget(
                      keyValue: arguments[0],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void onMovieTap(String keyValue, int index) async {
    final box =
        Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedMovies);
    final movie = loginViewModel.moviesDetailAllData[keyValue]![index];
    final currentUser = loginViewModel.userProfileInformation.value!.userName;

    // Create new FavoriteModel
    final newFavorite = FavoriteModel(
      key: keyValue,
      index: index,
      type: "movies",
      name: movie.name,
    );
    int userIndex =
        box.values.toList().indexWhere((model) => model.name == currentUser);
    if (userIndex >= 0) {
      RecentlyWatchedModel existingModel = box.getAt(userIndex)!;

      final updatedList =
          List<FavoriteModel>.from(existingModel.recentlyModelData)
            ..removeWhere((m) => m.name == movie.name)
            ..insert(0, newFavorite);

      if (updatedList.length > 10) {
        updatedList.removeRange(10, updatedList.length);
      }

      await box.putAt(
          userIndex,
          RecentlyWatchedModel(
            name: currentUser,
            recentlyModelData: updatedList,
          ));
    } else {
      await box.add(RecentlyWatchedModel(
        name: currentUser,
        recentlyModelData: [newFavorite],
      ));
    }
  }

  getDetail() async {
    loginViewModel.movieHaveData.value = 0;
    loginViewModel.movieHaveData.value =
        await detailViewModel.movieAllDetailApiCalling(
      url: loginViewModel.userProfileInformation.value!.url,
      password: loginViewModel.userProfileInformation.value!.password,
      userName: loginViewModel.userProfileInformation.value!.userName,
      action: "get_vod_info",
      vod_id: loginViewModel
          .moviesDetailAllData[arguments[0]]![arguments[1]].streamId,
      index: arguments[1],
      key: arguments[0],
    );
  }
}
