import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';
import 'package:quick_iptv_player/views/home_views/widgets/title_subtitle_text_widget.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../models/custom_models/resume_video_models/profile_resume_video_model.dart';
import '../../../models/custom_models/resume_video_models/resume_video_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/favorite_view_model.dart';
import '../../../view_models/login_view_model.dart';

class ContinueWatchingWidget extends StatefulWidget {
  const ContinueWatchingWidget({super.key});

  @override
  State<ContinueWatchingWidget> createState() => _ContinueWatchingWidgetState();
}

class _ContinueWatchingWidgetState extends State<ContinueWatchingWidget> {

  LoginViewModel loginViewModel = Get.find();

  FavoriteViewModel favoriteViewModel = Get.find();

  VideoPlayerViewModel videoPlayerViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Hive.box<ProfileFavoriteModel>("favoriteMovies").listenable(),
      builder: (context, item, _){
        return ValueListenableBuilder(
          valueListenable: Hive.box<ProfileResumeVideoModel>("continueWatchingMovies").listenable(),
          builder: (context, items, _){


            var profileIndex=items.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);
            ProfileResumeVideoModel profileResumeVideoModel=profileIndex==-1?ProfileResumeVideoModel(name: "", resumeVideoData: []):items.values.toList()[profileIndex];

            List<ResumeVideoModel> continueWatchingModel = profileResumeVideoModel.resumeVideoData;

            return continueWatchingModel.isEmpty?Offstage():Padding(
              padding: const EdgeInsets.fromLTRB(16.0,16.0,16.0,0.0),
              child: SizedBox(
                width: Get.size.width,
                height: 180.0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TitleSubtitleTextWidget(
                      title: "Continue You Watching",
                      subTitle: "Recent watched",
                    ),
                    const SizedBox(height: 10.0,),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        scrollDirection: Axis.horizontal,
                        itemBuilder: (context, index){

                          var isFavorite=false;

                          var profileIndex = item.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);


                          if (profileIndex >= 0) {

                            ProfileFavoriteModel profileFavoriteModelData = item.values.toList()[profileIndex];

                            var ind = profileFavoriteModelData.favoriteModelData.indexWhere((element) => element.name == loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]![continueWatchingModel[index].index].name);

                            if (ind < 0) {
                              isFavorite = false;
                            } else {
                              isFavorite = true;
                            }
                          }

                          return cardWidget(
                              logoUrl: loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]![continueWatchingModel[index].index].logo.toString(),
                              keyValue: continueWatchingModel[index].key,
                              name: loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]![continueWatchingModel[index].index].name.toString(),
                              index: continueWatchingModel[index].index,
                              isFavorite: isFavorite,
                              duration: continueWatchingModel[index].duration,
                              onTap: (){
                                var movie = loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]![continueWatchingModel[index].index];
                                List<String> videoUrls = loginViewModel.buildMovieStreamUrls(streamId: movie.streamId, extension: movie.extension);
                                var logoUrl = loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]==null?"":movie.logo.toString();
                                var name = movie.name;
                                Get.toNamed(Routes.videoPlayerView,arguments: [videoUrls.first,logoUrl,name,"movies",continueWatchingModel[index].key,continueWatchingModel[index].index,videoUrls]);
                              }
                          );
                        },
                        itemCount: continueWatchingModel.length,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget continueWatchingMovieListViewWidget(){
    return Expanded(
        child: ValueListenableBuilder(
          valueListenable: Hive.box<ProfileFavoriteModel>("continueWatchingMovies").listenable(),
          builder: (context, items, _){

            var profileIndex=items.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);
            ProfileFavoriteModel profileFavoriteModel=profileIndex==-1?ProfileFavoriteModel(name: "", favoriteModelData: []):items.values.toList()[profileIndex];

            List<FavoriteModel> continueWatchingModel = profileFavoriteModel.favoriteModelData;

            return continueWatchingModel.isEmpty?notWatchedAnythingYetWidget():ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 10.0),
              shrinkWrap: true,
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, index){
                return cardWidget(
                    logoUrl: loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]![continueWatchingModel[index].index].logo.toString(),
                    keyValue: continueWatchingModel[index].key,
                    name: loginViewModel.moviesDetailAllData[continueWatchingModel[index].key]![continueWatchingModel[index].index].name.toString(),
                    index: continueWatchingModel[index].index,
                    isFavorite: false,
                    onTap: (){

                    }
                );
              },
              itemCount: continueWatchingModel.length,
            );
          },
        )
    );
  }

  Widget cardWidget({onTap,logoUrl,keyValue,index,name,isFavorite,duration}){
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 10.0),
        child: Stack(
          children: [
            SizedBox(
              width: 140,
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.0),
                  child: ImageCustomWidget(url:logoUrl, errorIcon: "movies_icon",boxFit: BoxFit.cover,)
              ),
            ),
            Container(
              width: 140,
              color: AppColors.blackColor.withOpacity(0.2),
            ),
            Positioned(
              top: 5.0,
              right: 10.0,
              child: SmallButtonCustomWidget(
                icon: isFavorite!?'favorite_small_filled_icon':'favorite_small_icon',
                height: 30.0,
                addBg: true,
                bgColor: AppColors.whiteColor.withOpacity(0.2),
                width: 30.0,
                iconColor: isFavorite!?AppColors.primaryColor:AppColors.whiteColor,
                onTap: () {
                  favoriteViewModel.addOrRemoveFromFavorites(
                      key: keyValue,
                      index: index,
                      name: loginViewModel.moviesDetailAllData[keyValue]![index].name,
                      type: 'movies',
                      dataType: 'favoriteMovies',
                      context: context,
                      action: isFavorite!?"Remove":"Add"
                  );
                },
              ),
            ),
            Positioned(
              top: 0.0,
              right: 0.0,
              bottom: 0.0,
              left: 0.0,
              child: Center(
                child: SmallButtonCustomWidget(
                  icon: 'play_icon',
                  height: 30.0,
                  addBg: true,
                  bgColor: AppColors.whiteColor.withOpacity(0.5),
                  width: 30.0,
                  iconColor: AppColors.whiteColor,
                ),
              ),
            ),
            Positioned(
              right: 10.0,
              bottom: 10.0,
              left: 10.0,
              child: Center(
                child: Text(loginViewModel.moviesDetailAllData[keyValue]![index].name,style: TextStyle(color: AppColors.whiteColor,fontSize: 12,fontFamily: 'youtubeSansSemiBold'),maxLines: 1,overflow: TextOverflow.ellipsis,),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget notWatchedAnythingYetWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(height: 10.0,),
        const Text("Not watched anything Yet!",style: TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),),

      ],
    );
  }
}
