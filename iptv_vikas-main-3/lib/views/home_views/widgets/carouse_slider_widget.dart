import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/components/image_custom_widget.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/view_models/dashboard_view_model.dart';
import 'package:quick_iptv_player/view_models/favorite_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../routes/app_pages.dart';

class CarouseSliderWidget extends StatefulWidget {
  const CarouseSliderWidget({super.key});

  @override
  State<CarouseSliderWidget> createState() => _CarouseSliderWidgetState();
}

class _CarouseSliderWidgetState extends State<CarouseSliderWidget> {

  LoginViewModel loginViewModel = Get.find();

  DashboardViewModel dashboardViewModel = Get.find();

  FavoriteViewModel favoriteViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return SizedBox(
        height: 370,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            carouselSliderWidget(),
            carouselSliderIndicatorWidget(),
          ],
        ),
      );
    });
  }

  Widget carouselSliderWidget(){
    return Expanded(
      child: ValueListenableBuilder(
        valueListenable: Hive.box<ProfileFavoriteModel>("favoriteMovies").listenable(),
        builder: (context, favoriteItem, _){
           return CarouselSlider(
             items: loginViewModel.latestMoviesData
                 .map((item){

                   var indexValue;

                   for(int i=0 ; i<loginViewModel.moviesDetailAllData[item.categoryName]!.length ;i++){
                     if(loginViewModel.moviesDetailAllData[item.categoryName]![i].name==item.name){
                       indexValue=i;
                     }
                   }

                   var isFavorite=false;

                   var profileIndex = favoriteItem.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

                   if (profileIndex >= 0) {

                     ProfileFavoriteModel profileFavoriteModelData = favoriteItem.values.toList()[profileIndex];

                     var ind = profileFavoriteModelData.favoriteModelData.indexWhere((element) => element.name == loginViewModel.latestMoviesData[dashboardViewModel.currentTabIndex.value].name);

                     if (ind < 0) {
                       isFavorite = false;
                     } else {
                       isFavorite = true;
                     }
                   }
                   return Padding(
                     padding: const EdgeInsets.symmetric(horizontal: 8.0),
                     child: ClipRRect(
                         borderRadius: const BorderRadius.all(Radius.circular(20.0)),
                         child: Stack(
                           children: <Widget>[
                             SizedBox.expand(
                               child: ImageCustomWidget(
                                 url:item.logo,
                                 errorIcon: "movies_icon",
                                 boxFit: BoxFit.cover,
                               ),
                             ),
                             Positioned(
                               bottom: 0.0,
                               left: 0.0,
                               right: 0.0,
                               top: 0.0,
                               child: InkWell(
                                 hoverColor: Colors.transparent,
                                 highlightColor: Colors.transparent,
                                 focusColor: Colors.transparent,
                                 splashColor: Colors.transparent,
                                 onTap: (){
                                   Get.toNamed(Routes.movieDetailView,arguments: [item.categoryName,indexValue]);

                                 },
                                 child: Container(
                                   decoration: BoxDecoration(
                                     gradient: LinearGradient(
                                       colors: [
                                         AppColors.blackColor.withOpacity(0.0),
                                         AppColors.blackColor
                                       ],
                                       begin: Alignment.topCenter,
                                       end: Alignment.bottomCenter,
                                     ),
                                   ),
                                 ),
                               ),
                             ),
                             Positioned(
                               left: 10.0,
                               right: 10.0,
                               bottom: 16.0,
                               child: Row(
                                 children: [
                                   Expanded(
                                     child: Text(loginViewModel.latestMoviesData.length-1>=dashboardViewModel.currentTabIndex.value?loginViewModel.latestMoviesData[dashboardViewModel.currentTabIndex.value].name:"",style: const TextStyle(fontSize: 16,fontFamily: 'youtubeSansBold',color: AppColors.whiteColor),maxLines: 2,overflow: TextOverflow.ellipsis,textAlign: TextAlign.start,),
                                   ),
                                   SmallButtonCustomWidget(
                                     icon: 'favorite_small_filled_icon',
                                     height: 30.0,
                                     addBg: true,
                                     bgColor: AppColors.whiteColor.withOpacity(0.2),
                                     width: 30.0,
                                     iconColor: isFavorite?AppColors.primaryColor:AppColors.whiteColor,
                                     onTap: () {
                                       favoriteViewModel.addOrRemoveFromFavorites(
                                           key: item.categoryName,
                                           index: indexValue!,
                                           name: loginViewModel.moviesDetailAllData[item.categoryName]![indexValue].name,
                                           type: 'movies',
                                           dataType: 'favoriteMovies',
                                           context: context,
                                           action: isFavorite?"Remove":"Add"
                                       );
                                     },
                                   ),
                                   const SizedBox(width: 10.0,),
                                   SmallButtonCustomWidget(
                                     icon: 'play_icon',
                                     height: 30.0,
                                     addBg: true,
                                     bgColor: AppColors.whiteColor.withOpacity(0.2),
                                     width: 30.0,
                                     iconColor: AppColors.whiteColor,
                                     onTap: () {
                                       var movie = loginViewModel.moviesDetailAllData[item.categoryName]![indexValue];
                                       List<String> videoUrls = loginViewModel.buildMovieStreamUrls(streamId: movie.streamId, extension: movie.extension);
                                       var logoUrl = loginViewModel.moviesDetailAllData[item.categoryName]==null?"":movie.logo.toString();
                                       var name = movie.name;
                                       Get.toNamed(Routes.videoPlayerView,arguments: [videoUrls.first,logoUrl,name,"movies",item.categoryName,indexValue,videoUrls]);
                                     },
                                   ),
                                 ],
                               ),
                             ),
                           ],
                         )),
                   );
             }).toList(),
             carouselController: dashboardViewModel.buttonCarouselController,
             options: CarouselOptions(
                 autoPlay: true,
                 viewportFraction: 0.8,
                 enlargeCenterPage: false,
                 aspectRatio: 1.1,
                 onPageChanged: (index, reason) async {
                   dashboardViewModel.currentTabIndex.value=index;
                 }),
           );
        },
      ),
    );
  }

  Widget carouselSliderIndicatorWidget(){
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: loginViewModel.latestMoviesData.asMap().entries.map((entry) {
        return entry.key<5?GestureDetector(
          onTap: () => dashboardViewModel.buttonCarouselController.animateToPage(entry.key),
          child: Container(
            width: 8.0,
            height: 8.0,
            margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dashboardViewModel.currentTabIndex.value % 5 == entry.key ?AppColors.primaryColor:AppColors.greyColor),
          ),
        ):const Offstage();
      }).toList(),
    );
  }
}
