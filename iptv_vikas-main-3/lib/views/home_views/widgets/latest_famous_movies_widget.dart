import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/components/image_custom_widget.dart';
import 'package:quick_iptv_player/services/ad_service.dart';
import 'package:quick_iptv_player/view_models/favorite_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import 'title_subtitle_text_widget.dart';

class LatestFamousMoviesWidget extends StatefulWidget {
  const LatestFamousMoviesWidget({super.key});

  @override
  State<LatestFamousMoviesWidget> createState() =>
      _LatestFamousMoviesWidgetState();
}

class _LatestFamousMoviesWidgetState extends State<LatestFamousMoviesWidget> {
  LoginViewModel loginViewModel = Get.find();

  FavoriteViewModel favoriteViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: SizedBox(
        width: Get.size.width,
        height: 210.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TitleSubtitleTextWidget(
              title: "Top 10 Movies",
              subTitle: "Most Famous Movies",
            ),
            const SizedBox(
              height: 20.0,
            ),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable:
                    Hive.box<ProfileFavoriteModel>("favoriteMovies")
                        .listenable(),
                builder: (context, item, _) {
                  return Obx(() {
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      scrollDirection: Axis.horizontal,
                      itemCount: loginViewModel.latestMoviesData.length < 10
                          ? loginViewModel.latestMoviesData.length
                          : 10,
                      itemBuilder: (context, index) {
                        var indexValue;

                        for (int i = 0;
                            i <
                                loginViewModel
                                    .moviesDetailAllData[loginViewModel
                                        .latestMoviesData[index].categoryName]!
                                    .length;
                            i++) {
                          if (loginViewModel
                                  .moviesDetailAllData[loginViewModel
                                      .latestMoviesData[index].categoryName]![i]
                                  .name ==
                              loginViewModel.latestMoviesData[index].name) {
                            indexValue = i;
                          }
                        }

                        var isFavorite = false;

                        var profileIndex = item.keys.toList().indexOf(
                            loginViewModel.userProfileInformation.value!.name);

                        if (profileIndex >= 0) {
                          ProfileFavoriteModel profileFavoriteModelData =
                              item.values.toList()[profileIndex];

                          var ind = profileFavoriteModelData.favoriteModelData
                              .indexWhere((element) =>
                                  element.name ==
                                  loginViewModel.latestMoviesData[index].name);

                          if (ind < 0) {
                            isFavorite = false;
                          } else {
                            isFavorite = true;
                          }
                        }

                        return Row(
                          children: [
                            cardWidget(
                              isFavorite: isFavorite,
                              index: index,
                              indexValue: indexValue,
                              keyValue: loginViewModel
                                  .latestMoviesData[index].categoryName,
                              onTap: () async {
                                AdService.to.maybeShowInterstitial(
                                  placement: 'latest_movies_open_detail',
                                  onContinue: () {
                                    Get.toNamed(
                                      Routes.movieDetailView,
                                      arguments: [
                                        loginViewModel.latestMoviesData[index]
                                            .categoryName,
                                        indexValue
                                      ],
                                    );
                                  },
                                );
                              },
                            ),
                            const SizedBox(
                              width: 10.0,
                            ),
                          ],
                        );
                      },
                    );
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cardWidget({onTap, index, indexValue, keyValue, isFavorite}) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Stack(
        children: [
          SizedBox(
            width: 110,
            child: ClipRRect(
                borderRadius: BorderRadius.circular(16.0),
                child: ImageCustomWidget(
                  url: loginViewModel.latestMoviesData[index!].logo.toString(),
                  errorIcon: "movies_icon",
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
              iconColor:
                  isFavorite! ? AppColors.primaryColor : AppColors.whiteColor,
              onTap: () {
                favoriteViewModel.addOrRemoveFromFavorites(
                    key: keyValue,
                    index: indexValue!,
                    name: loginViewModel
                        .moviesDetailAllData[keyValue]![indexValue].name,
                    type: 'movies',
                    dataType: 'favoriteMovies',
                    context: context,
                    action: isFavorite! ? "Remove" : "Add");
              },
            ),
          )
        ],
      ),
    );
  }
}
