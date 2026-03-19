import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/favorite_view_model.dart';

class SingleLiveTvCategoryListViewWidget extends StatefulWidget {
  final String? liveTvKey;
  const SingleLiveTvCategoryListViewWidget({super.key,this.liveTvKey});

  @override
  State<SingleLiveTvCategoryListViewWidget> createState() => _SingleLiveTvCategoryListViewWidgetState();
}

class _SingleLiveTvCategoryListViewWidgetState extends State<SingleLiveTvCategoryListViewWidget> {

  LoginViewModel loginViewModel = Get.find();

  FavoriteViewModel favoriteViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return  Expanded(
      child: ValueListenableBuilder(
        valueListenable: Hive.box<ProfileFavoriteModel>("favoriteLiveTv").listenable(),
        builder: (context, item, _){
          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            scrollDirection: Axis.vertical,
            itemCount: loginViewModel.liveTvDetailAllData[widget.liveTvKey]==null?0:loginViewModel.liveTvDetailAllData[widget.liveTvKey]!.length,
            itemBuilder: (context, index) {

              var isFavorite=false;

              var profileIndex = item.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

              if (profileIndex >= 0) {

                ProfileFavoriteModel profileFavoriteModelData = item.values.toList()[profileIndex];

                var ind = profileFavoriteModelData.favoriteModelData.indexWhere((element) => element.name == loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].name);

                if (ind < 0) {
                  isFavorite = false;
                } else {
                  isFavorite = true;
                }

              }

              return cardWidget(
                  isFavorite: isFavorite,
                  keyValue: widget.liveTvKey,
                  logoUrl: loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].logo.toString(),
                  name: loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].name.toString(),
                  index: index,
                  onTap: (){
                    var videoUrl = loginViewModel.buildStreamUrl(
                      streamId: loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].streamId,
                      m3uPlayUrl: loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].m3uPlayUrl,
                      streamType: "live tv",
                    );
                    var name = loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].name.toString();
                    var logoUrl = loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].logo.toString();
                    var httpReferrer = loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].httpReferrer;
                    var httpUserAgent= loginViewModel.liveTvDetailAllData[widget.liveTvKey]![index].httpUserAgent;
                    Get.toNamed(Routes.videoPlayerView,arguments: [videoUrl,logoUrl,name,"live tv",widget.liveTvKey,index, httpReferrer, httpUserAgent]);
                  }
              );
            },
          );
        },
      ),
    );
  }

  Widget cardWidget({logoUrl,keyValue,index,onTap,name,isFavorite}){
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
              icon: isFavorite?'favorite_filled_icon':'favorite_icon',
              height: 30.0,
              addBg: true,
              bgColor: AppColors.whiteColor.withOpacity(0.4),
              width: 30.0,
              iconColor: isFavorite?AppColors.primaryColor:AppColors.whiteColor,
              onTap: () {
                favoriteViewModel.addOrRemoveFromFavorites(
                    key: keyValue,
                    index: index,
                    name: loginViewModel.liveTvDetailAllData[keyValue]![index].name,
                    type: 'live tv',
                    dataType: 'favoriteLiveTv',
                    context: context,
                    action: isFavorite?"Remove":"Add"
                );
              },
            )
          ],
        ),
      ),
    );
  }


  epgTextWidget({keyValue, indexValue}) {
    String? epgChannelId = loginViewModel.liveTvDetailAllData[keyValue]![indexValue].epgChannelId;
    
    if (epgChannelId == null || epgChannelId.isEmpty || !loginViewModel.epgData.containsKey(epgChannelId)) {
      return const Text("No Program Found", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: AppColors.greyColor, fontFamily: 'youtubeSans'));
    }

    var channelEpg = loginViewModel.epgData[epgChannelId];
    List<dynamic> programmes = channelEpg['programmes'] ?? [];

    if (programmes.isEmpty) {
      return const Text("No Program Found", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: AppColors.greyColor, fontFamily: 'youtubeSans'));
    }

    var nowTitle;
    for (var program in programmes) {
      if (loginViewModel.checkDateTime(program['start'], program['stop'])) {
        nowTitle = program['title'];
        break;
      }
    }

    return nowTitle == null
        ? const Text("No Program Found", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: AppColors.greyColor, fontFamily: 'youtubeSans'))
        : Text("$nowTitle", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: AppColors.primaryColor, fontFamily: 'youtubeSans'));
  }
}
