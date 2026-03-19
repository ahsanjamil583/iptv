import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/favorite_view_model.dart';

class LiveTvSearchListViewWidget extends StatefulWidget {
  const LiveTvSearchListViewWidget({super.key});

  @override
  State<LiveTvSearchListViewWidget> createState() =>
      _LiveTvSearchListViewWidgetState();
}

class _LiveTvSearchListViewWidgetState extends State<LiveTvSearchListViewWidget> {
  final SearchViewModel searchViewModel = Get.find();
  final FavoriteViewModel favoriteViewModel = Get.find();
  final LoginViewModel loginViewModel = Get.find();
  StreamSubscription<dynamic>? _searchedDataSubscription;

  @override
  void initState() {
    super.initState();
    _searchedDataSubscription = searchViewModel.searchedData.listen((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _searchedDataSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (searchViewModel.searchedData.isEmpty) {
      return noDataFoundWidget();
    }

    return ValueListenableBuilder(
      valueListenable: Hive.box<ProfileFavoriteModel>("favoriteLiveTv").listenable(),
      builder: (context, item, _) {
        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          scrollDirection: Axis.vertical,
          itemCount: searchViewModel.searchedData.length,
          itemBuilder: (context, index) {
            var isFavorite = false;

            final profileIndex =
                item.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

            if (profileIndex >= 0) {
              final ProfileFavoriteModel profileFavoriteModelData =
                  item.values.toList()[profileIndex];

              final ind = profileFavoriteModelData.favoriteModelData.indexWhere(
                (element) => element.name == searchViewModel.searchedData[index].name,
              );

              isFavorite = ind >= 0;
            }

            return cardWidget(
              isFavorite: isFavorite,
              logoUrl: searchViewModel.searchedData[index].logo.toString(),
              name: searchViewModel.searchedData[index].name.toString(),
              keyValue: searchViewModel.searchedData[index].categoryName.toString(),
              index: searchViewModel.searchedData[index].index,
              onTap: () {
                final videoUrl = loginViewModel.buildStreamUrl(
                  streamId: searchViewModel.searchedData[index].streamId,
                  m3uPlayUrl: searchViewModel.searchedData[index].m3uPlayUrl,
                  streamType: "live tv",
                );
                final name = searchViewModel.searchedData[index].name;
                final logoUrl = searchViewModel.searchedData[index].logo.toString();
                Get.toNamed(
                  Routes.videoPlayerView,
                  arguments: [
                    videoUrl,
                    logoUrl,
                    name,
                    "live tv",
                    searchViewModel.searchedData[index].categoryName.toString(),
                    searchViewModel.searchedData[index].index,
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget cardWidget({logoUrl, keyValue, index, onTap, name, isFavorite}) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: SizedBox(
        height: 98,
        width: Get.size.width,
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              padding: const EdgeInsets.all(6.0),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: ImageCustomWidget(
                url: logoUrl,
                errorIcon: "live_tv_icon",
                boxFit: BoxFit.contain,
                type: 'Live Tv',
              ),
            ),
            const SizedBox(width: 18.0),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.whiteColor,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  epgTextWidget(
                    keyValue: keyValue,
                    indexValue: index,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18.0),
            SmallButtonCustomWidget(
              icon: isFavorite ? 'favorite_filled_icon' : 'favorite_icon',
              height: 30.0,
              addBg: true,
              bgColor: AppColors.whiteColor.withOpacity(0.4),
              width: 30.0,
              iconColor:
                  isFavorite ? AppColors.primaryColor : AppColors.whiteColor,
              onTap: () {
                favoriteViewModel.addOrRemoveFromFavorites(
                  key: keyValue,
                  index: index,
                  name: loginViewModel.liveTvDetailAllData[keyValue]![index].name,
                  type: 'live tv',
                  dataType: 'favoriteLiveTv',
                  context: context,
                  action: isFavorite ? "Remove" : "Add",
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget epgTextWidget({keyValue, indexValue}) {
    final index = loginViewModel.epgData.keys
        .toList()
        .indexWhere((element) => element == loginViewModel.liveTvDetailAllData[keyValue]![indexValue].epgChannelId);
    var nowTitle;
    if (index < 0) {
      return const Text(
        "No Program Found",
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: AppColors.greyColor,
          fontFamily: 'youtubeSans',
        ),
      );
    } else {
      if (loginViewModel
          .epgData[loginViewModel.epgData.keys.toList()[index]]['programmes']
          .isEmpty) {
        return const Text(
          "No Program Found",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.greyColor,
            fontFamily: 'youtubeSans',
          ),
        );
      } else {
        for (int i = 0;
            i <
                loginViewModel
                    .epgData[loginViewModel.epgData.keys.toList()[index]]['programmes']
                    .length;
            i++) {
          final a = loginViewModel.checkDateTime(
            loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['start'],
            loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['stop'],
          );
          if (a) {
            nowTitle =
                "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";
            break;
          }
        }
        return nowTitle == null
            ? const Text(
                "No Program Found",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.greyColor,
                  fontFamily: 'youtubeSans',
                ),
              )
            : Text(
                "$nowTitle",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primaryColor,
                  fontFamily: 'youtubeSans',
                ),
              );
      }
    }
  }

  Widget noDataFoundWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(height: 10.0),
        const Text(
          "No Data Found!",
          style: TextStyle(
            color: AppColors.greyColor,
            fontSize: 14,
            fontFamily: 'youtubeSansSemiBold',
          ),
        ),
      ],
    );
  }
}
