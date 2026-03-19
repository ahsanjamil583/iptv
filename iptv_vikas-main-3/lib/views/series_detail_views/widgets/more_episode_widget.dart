import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../components/image_custom_widget.dart';
import '../../../routes/app_pages.dart';

LoginViewModel loginViewModel = Get.find();

class MoreEpisodeWidget extends StatelessWidget {
  final String? keyValue;
  final int? indexValue;

  const MoreEpisodeWidget({super.key, this.keyValue, this.indexValue});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "More Episode",
                style: TextStyle(
                    fontSize: 14,
                    color: AppColors.whiteColor,
                    fontFamily: 'youtubeSansSemiBold'),
              ),
              InkWell(
                hoverColor: Colors.transparent,
                highlightColor: Colors.transparent,
                focusColor: Colors.transparent,
                splashColor: Colors.transparent,
                onTap: () {
                  _seasonsBottomSheet(context);
                },
                child: Row(
                  children: [
                    Text(
                      "Season ${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}",
                      style: TextStyle(
                          fontSize: 14,
                          color: AppColors.whiteColor,
                          fontFamily: 'youtubeSansSemiBold'),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    SvgPicture.asset('assets/icons/down_arrow_icon.svg'),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(
            height: 12,
          ),
          episodesListViewWidget()
        ],
      );
    });
  }

  Widget episodesListViewWidget() {
    return loginViewModel
                .seriesDetailAllData[keyValue]![indexValue!].videoAllDetail ==
            null
        ? const Offstage()
        : SizedBox(
            height: 120,
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              scrollDirection: Axis.horizontal,
              itemCount: loginViewModel
                              .seriesDetailAllData[keyValue]![indexValue!]
                              .videoAllDetail
                              .episodes[
                          "${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"] ==
                      null
                  ? 0
                  : loginViewModel
                      .seriesDetailAllData[keyValue]![indexValue!]
                      .videoAllDetail
                      .episodes[
                          "${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"]
                      .length,
              itemBuilder: (context, index) {
                return InkWell(
                  hoverColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  splashColor: Colors.transparent,
                  onTap: () {
                    var episodeData = loginViewModel
                                .seriesDetailAllData[keyValue]![indexValue!]
                                .videoAllDetail
                                .episodes[
                            "${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"]
                        [index];

                    var videoUrl =
                        "${loginViewModel.userProfileInformation.value!.url}/series/"
                        "${loginViewModel.userProfileInformation.value!.userName}/"
                        "${loginViewModel.userProfileInformation.value!.password}/"
                        "${episodeData.id}.${episodeData.containerExtension}";

                    /* var videoUrl =
                        "${loginViewModel.userProfileInformation.value!.url}/series/${loginViewModel.userProfileInformation.value!.userName}/${loginViewModel.userProfileInformation.value!.password}/${loginViewModel.seriesDetailAllData[keyValue]![0].videoAllDetail.episodes!["${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"]![0].id}.${loginViewModel.seriesDetailAllData[keyValue]![0].videoAllDetail.episodes!["${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"]![0].containerExtension}";
                   */
                    var logoUrl =
                        loginViewModel.seriesDetailAllData[keyValue] == null
                            ? ""
                            : loginViewModel
                                .seriesDetailAllData[keyValue]![index].logo
                                .toString();
                    var name = loginViewModel
                        .seriesDetailAllData[keyValue]![index].name;
                    Get.toNamed(Routes.videoPlayerView, arguments: [
                      videoUrl,
                      logoUrl,
                      name,
                      "series",
                      keyValue,
                      indexValue,
                    ]);
                  },
                  child: Container(
                    width: 160,
                    padding: const EdgeInsets.all(5.0),
                    child: Stack(
                      children: [
                        Container(
                            width: 160,
                            height: 120,
                            decoration: BoxDecoration(
                                color: AppColors.greyColor,
                                borderRadius: BorderRadius.circular(16.0)),
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(16.0),
                                child: ImageCustomWidget(
                                  url: loginViewModel
                                              .seriesDetailAllData[keyValue] ==
                                          null
                                      ? ""
                                      : loginViewModel
                                          .seriesDetailAllData[keyValue]![
                                              indexValue!]
                                          .logo
                                          .toString(),
                                  errorIcon: "series_icon",
                                  boxFit: BoxFit.cover,
                                ))),
                        Container(
                          decoration: BoxDecoration(
                              borderRadius:
                                  const BorderRadius.all(Radius.circular(16.0)),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.blackColor.withOpacity(0.0),
                                  AppColors.blackColor.withOpacity(0.8),
                                ],
                              )),
                        ),
                        Positioned(
                          bottom: 10.0,
                          left: 10.0,
                          right: 10.0,
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Ep. ${index + 1}",
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.whiteColor,
                                        fontFamily: 'youtubeSansSemiBold'),
                                  ),
                                  const SizedBox(
                                    width: 6.0,
                                  ),
                                  Text(
                                    "${loginViewModel.seriesDetailAllData[keyValue] == null ? "" : loginViewModel.seriesDetailAllData[keyValue]![indexValue!].videoAllDetail.episodes?[loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]]?[index].info?.duration ?? ""}",
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.whiteColor,
                                        fontFamily: 'youtubeSansSemiBold'),
                                  ),
                                ],
                              )
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
          );
  }

  void _seasonsBottomSheet(context) {
    showModalBottomSheet(
        backgroundColor: AppColors.backgroundColor,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
                topRight: Radius.circular(25.0),
                topLeft: Radius.circular(25.0))),
        context: context,
        builder: (BuildContext bc) {
          return WillPopScope(
            onWillPop: () async {
              return true;
            },
            child: Container(
              height: Get.size.height * 0.24,
              width: Get.size.width,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    textAlign: TextAlign.center,
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'All ',
                          style: const TextStyle(
                              color: AppColors.primaryColor,
                              fontSize: 20,
                              fontFamily: 'youtubeSansBold'),
                        ),
                        TextSpan(
                          text: 'Seasons',
                          style: const TextStyle(
                              color: AppColors.whiteColor,
                              fontSize: 20,
                              fontFamily: 'youtubeSansBold'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 10.0,
                  ),
                  Expanded(
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: loginViewModel.seasonList.length,
                      itemBuilder: (context, index) {
                        return InkWell(
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          splashColor: Colors.transparent,
                          onTap: () {
                            loginViewModel.selectedSeasonIndex.value =
                                loginViewModel.seasonList.keys.toList()[index];
                            Get.back();
                          },
                          child: Container(
                            height: 45,
                            width: Get.size.width,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10.0),
                            decoration: BoxDecoration(
                              color: loginViewModel.selectedSeasonIndex.value ==
                                      index
                                  ? AppColors.primaryColor
                                  : null,
                              borderRadius: BorderRadius.circular(10.0),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.circle,
                                  color: AppColors.whiteColor,
                                  size: 6.0,
                                ),
                                const SizedBox(
                                  width: 10.0,
                                ),
                                Text(
                                  "Season ${loginViewModel.seasonList[index]}",
                                  style: const TextStyle(
                                      color: AppColors.whiteColor,
                                      fontSize: 14,
                                      fontFamily: 'youtubeSansBold'),
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        }).then((result) {});
  }
}
