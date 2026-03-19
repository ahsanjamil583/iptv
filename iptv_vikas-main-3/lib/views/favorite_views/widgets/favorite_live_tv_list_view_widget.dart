import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/favorite_model.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/favorite_view_model.dart';
import '../../../view_models/login_view_model.dart';

class FavoriteLiveTvListViewWidget extends StatefulWidget {
  const FavoriteLiveTvListViewWidget({super.key});

  @override
  State<FavoriteLiveTvListViewWidget> createState() => _FavoriteLiveTvListViewWidgetState();
}

class _FavoriteLiveTvListViewWidgetState extends State<FavoriteLiveTvListViewWidget> {

  LoginViewModel loginViewModel = Get.find();

  FavoriteViewModel favoriteViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
        valueListenable: Hive.box<ProfileFavoriteModel>("favoriteLiveTv").listenable(),
        builder: (context, items, _){

          var profileIndex=items.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);
          ProfileFavoriteModel profileFavoriteModel=profileIndex==-1?ProfileFavoriteModel(name: "", favoriteModelData: []):items.values.toList()[profileIndex];

          List<FavoriteModel> favoriteModel = profileFavoriteModel.favoriteModelData;

          return favoriteModel.isEmpty?ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            children: [
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.45,
                child: notWatchedAnythingYetWidget(),
              ),
            ],
          ):ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            scrollDirection: Axis.vertical,
            itemCount: favoriteModel.length,
            itemBuilder: (context, index) {
              return cardWidget(
                  keyValue: favoriteModel[index].key,
                  logoUrl: loginViewModel.liveTvDetailAllData[favoriteModel[index].key]![favoriteModel[index].index].logo.toString(),
                  name: loginViewModel.liveTvDetailAllData[favoriteModel[index].key]![favoriteModel[index].index].name.toString(),
                  index: favoriteModel[index].index,
                  onTap: (){
                    var videoUrl = loginViewModel.buildStreamUrl(
                      streamId: loginViewModel.liveTvDetailAllData[favoriteModel[index].key]![favoriteModel[index].index].streamId,
                      m3uPlayUrl: loginViewModel.liveTvDetailAllData[favoriteModel[index].key]![favoriteModel[index].index].m3uPlayUrl,
                      streamType: "live tv",
                    );
                    var name = loginViewModel.liveTvDetailAllData[favoriteModel[index].key]![favoriteModel[index].index].name.toString();
                    var logoUrl = loginViewModel.liveTvDetailAllData[favoriteModel[index].key]![favoriteModel[index].index].logo.toString();
                    Get.toNamed(Routes.videoPlayerView,arguments: [videoUrl,logoUrl,name,"live tv",favoriteModel[index].key,favoriteModel[index].index]);
                  }
              );
            },
          );
        },
    );
  }

  Widget cardWidget({logoUrl,keyValue,index,onTap,name}){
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
                  borderRadius: BorderRadius.circular(16.0)
              ),
              child: ImageCustomWidget(url:logoUrl, errorIcon: "live_tv_icon",boxFit: BoxFit.contain,type: 'Live Tv'),
            ),
            const SizedBox(width: 18.0,),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 14,color: AppColors.whiteColor,fontFamily: 'youtubeSansSemiBold')),
                  epgTextWidget(
                      keyValue: keyValue,
                      indexValue: index
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18.0,),
            SmallButtonCustomWidget(
              icon: 'favorite_filled_icon',
              height: 30.0,
              addBg: true,
              bgColor: AppColors.whiteColor.withOpacity(0.4),
              width: 30.0,
              iconColor: AppColors.primaryColor,
              onTap: () {
                favoriteViewModel.addOrRemoveFromFavorites(
                    key: keyValue,
                    index: index,
                    name: loginViewModel.liveTvDetailAllData[keyValue]![index].name,
                    type: 'live tv',
                    dataType: 'favoriteLiveTv',
                    context: context,
                    action: "Remove"
                );
              },
            )
          ],
        ),
      ),
    );
  }

  epgTextWidget({keyValue,indexValue}) {
    var index = loginViewModel.epgData.keys.toList().indexWhere((element) => element == loginViewModel.liveTvDetailAllData[keyValue]![indexValue].epgChannelId);
    var nowTitle;
    if (index < 0) {
      return  const Text("No Program Found",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans'));
    } else {
      if (loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].isEmpty) {
        return  const Text("No Program Found",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans'));
      } else {
        for (int i = 0; i < loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].length; i++) {
          bool a = loginViewModel.checkDateTime(loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['start'], loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['stop']);
          if (a) {
            if (i == loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'].length - 1) {
              nowTitle = "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";
            } else {
              nowTitle = "${loginViewModel.epgData[loginViewModel.epgData.keys.toList()[index]]['programmes'][i]['title']}";
            }
            break;
          }
        }
        return nowTitle == null
            ? const Text("No Program Found",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.greyColor,fontFamily: 'youtubeSans'))
            : Text("$nowTitle",maxLines: 1,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: 12,color: AppColors.primaryColor,fontFamily: 'youtubeSans'));
      }
    }
  }

  Widget notWatchedAnythingYetWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(height: 10.0,),
        const Text("No data available",style: TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),),

      ],
    );
  }
}
