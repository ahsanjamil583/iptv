import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../app_constant.dart';
import '../../components/button_custom_widget.dart';
import '../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../models/recently_watched_model.dart';
import '../../routes/app_pages.dart';
import '../../src/colors/colors.dart';
import '../../view_models/detail_view_model.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/login_view_model.dart';
import 'widgets/more_episode_widget.dart';
import 'widgets/series_cast_widget.dart';
import 'widgets/series_crew_widget.dart';
import 'widgets/series_details_widget.dart';
import 'widgets/top_widget.dart';
import 'widgets/you_may_also_like_widget.dart';

class SeriesDetailView extends StatefulWidget {
  const SeriesDetailView({super.key});

  @override
  State<SeriesDetailView> createState() => _SeriesDetailViewState();
}

class _SeriesDetailViewState extends State<SeriesDetailView> {

  LoginViewModel loginViewModel = Get.find();

  DetailViewModel detailViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  var arguments = Get.arguments;

  @override
  void initState() {
    // TODO: implement initState
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'series_detail_screen');
    getDetail();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
          child: Obx((){
            return SizedBox(
              height: Get.size.height,
              width: Get.size.width,
              child: Column(
                children: [
                  TopWidget(keyValue: arguments[0],index: arguments[1],),
                  Expanded(child: loginViewModel.seriesHaveData.value==0?const Center(
                    child: CircularProgressIndicator(color: AppColors.primaryColor,),
                  ):loginViewModel.seriesHaveData.value==2?noDataFoundWidget():contentWidget())
                ],
              ),
            );
          })
      ),
    );
  }

  Widget noDataFoundWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(height: 10.0,),
        const Text("No Data Found!",style: TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),),

      ],
    );
  }

  Widget contentWidget(){
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 8.0),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            ButtonCustomWidget(
              height: 50.0,
              title: "Watch Now",
              buttonColor: AppColors.primaryColor,
              onTap: (){
                var ext = loginViewModel.seriesDetailAllData[arguments[0]]![arguments[1]].videoAllDetail.episodes!["${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"]![0].containerExtension;
                var safeExt = (ext == null || ext.toString().isEmpty || ext.toString() == "null") ? "mp4" : ext;
                var videoUrl = "${loginViewModel.userProfileInformation.value!.url}/series/${loginViewModel.userProfileInformation.value!.userName}/${loginViewModel.userProfileInformation.value!.password}/${loginViewModel.seriesDetailAllData[arguments[0]]![arguments[1]].videoAllDetail.episodes!["${loginViewModel.seasonList[loginViewModel.selectedSeasonIndex.value]}"]![0].id}.$safeExt";
                var logoUrl = loginViewModel.seriesDetailAllData[arguments[0]]==null?"":loginViewModel.seriesDetailAllData[arguments[0]]![arguments[1]].logo.toString();
                var name = loginViewModel.seriesDetailAllData[arguments[0]]![arguments[1]].name;
                onMovieTap(arguments[0], arguments[1]);
                Get.toNamed(Routes.videoPlayerView,arguments: [videoUrl,logoUrl,name,"series",arguments[0],arguments[1]]);
              },
            ),
            const SizedBox(height: 25.0,),
            MoreEpisodeWidget(keyValue: arguments[0],indexValue: arguments[1],),
            const SizedBox(height: 25.0,),
            SeriesDetailsWidget(keyValue: arguments[0],index: arguments[1],),
            const SizedBox(height: 16.0,),
            SeriesCastWidget(keyValue: arguments[0],indexValue: arguments[1],),
            SeriesCrewWidget(keyValue: arguments[0],indexValue: arguments[1],),
            YouMayAlsoLikeWidget(keyValue: arguments[0],),
          ],
        ),
      ),
    );
  }
  void onMovieTap(String keyValue, int index) async {
    final box = Hive.box<RecentlyWatchedModel>(AppConstant.recentlyWatchedSeries);
    final movie = loginViewModel.seriesDetailAllData[keyValue]![index];
    final currentUser = loginViewModel.userProfileInformation.value!.userName;

    // Create new FavoriteModel
    final newFavorite = FavoriteModel(
      key: keyValue,
      index: index,
      type: "series",
      name: movie.name,
    );
    int userIndex = box.values.toList().indexWhere((model) => model.name == currentUser);
    if (userIndex >= 0) {
      RecentlyWatchedModel existingModel = box.getAt(userIndex)!;

      final updatedList = List<FavoriteModel>.from(existingModel.recentlyModelData)
        ..removeWhere((m) => m.name == movie.name)
        ..insert(0, newFavorite);

      if (updatedList.length > 10) {
        updatedList.removeRange(10, updatedList.length);
      }

      await box.putAt(userIndex, RecentlyWatchedModel(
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
    loginViewModel.seriesHaveData.value = 0;
    loginViewModel.seriesHaveData.value = await detailViewModel.seriesAllDetailApiCalling(
      url: loginViewModel.userProfileInformation.value!.url,
      password: loginViewModel.userProfileInformation.value!.password,
      userName: loginViewModel.userProfileInformation.value!.userName,
      action: "get_series_info",
      series_id: loginViewModel.seriesDetailAllData[arguments[0]]![arguments[1]].streamId,
      index: arguments[1],
      key: arguments[0],
    );

  }
}
