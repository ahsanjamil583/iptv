import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/view_models/favorite_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/search_view_model.dart';

class SeriesSearchListViewWidget extends StatefulWidget {
  const SeriesSearchListViewWidget({super.key});

  @override
  State<SeriesSearchListViewWidget> createState() => _SeriesSearchListViewWidgetState();
}

class _SeriesSearchListViewWidgetState extends State<SeriesSearchListViewWidget> {

  SearchViewModel searchViewModel = Get.find();

  FavoriteViewModel favoriteViewModel = Get.find();

  LoginViewModel loginViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return searchViewModel.searchedData.isEmpty?noDataFoundWidget():
      ValueListenableBuilder(
        valueListenable: Hive.box<ProfileFavoriteModel>("favoriteSeries").listenable(),
        builder: (context, item, _){
          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 10.0),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3,mainAxisSpacing: 12.0,childAspectRatio: 9/16,crossAxisSpacing: 16.0),
            itemBuilder: (context, index){

              var isFavorite=false;

              var profileIndex = item.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);


              if (profileIndex >= 0) {

                ProfileFavoriteModel profileFavoriteModelData = item.values.toList()[profileIndex];

                var ind = profileFavoriteModelData.favoriteModelData.indexWhere((element) => element.name == searchViewModel.searchedData[index].name);

                if (ind < 0) {
                  isFavorite = false;
                } else {
                  isFavorite = true;
                }
              }

              return cardWidget(
                  isFavorite: isFavorite,
                  logoUrl: searchViewModel.searchedData[index].logo.toString(),
                  keyValue: searchViewModel.searchedData[index].categoryName.toString(),
                  name: searchViewModel.searchedData[index].name.toString(),
                  index: searchViewModel.searchedData[index].index,
                  onTap: (){
                    Get.toNamed(Routes.seriesDetailView,arguments: [searchViewModel.searchedData[index].categoryName, searchViewModel.searchedData[index].index,]);
                  }
              );
            },
            itemCount: searchViewModel.searchedData.length,
          );
        },
      );
    });
  }

  Widget cardWidget({onTap,logoUrl,keyValue,index,name,isFavorite}){
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                SizedBox(
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(16.0),
                      child: ImageCustomWidget(url:logoUrl, errorIcon: "series_icon",boxFit: BoxFit.cover,)
                  ),
                ),
                Positioned(
                  top: 5.0,
                  right: 8.0,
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
                          index: index!,
                          name: loginViewModel.seriesDetailAllData[keyValue]![index].name,
                          type: 'series',
                          dataType: 'favoriteSeries',
                          context: context,
                          action: isFavorite!?"Remove":"Add"
                      );
                    },
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 10.0,),
          Text(name,maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 12,color: AppColors.whiteColor,fontFamily: 'youtubeSansSemiBold')),
          const SizedBox(height: 10.0,),
        ],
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
}
