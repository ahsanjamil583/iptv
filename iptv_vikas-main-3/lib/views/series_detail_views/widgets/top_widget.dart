import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/favorite_view_model.dart';
import '../../../view_models/login_view_model.dart';

LoginViewModel loginViewModel = Get.find();

FavoriteViewModel favoriteViewModel = Get.find();

class TopWidget extends StatefulWidget {
  final String? keyValue;
  final int? index;
  const TopWidget({super.key,this.keyValue,this.index});

  @override
  State<TopWidget> createState() => _TopWidgetState();
}

class _TopWidgetState extends State<TopWidget> {

  bool? isFavorite;

  @override
  void initState() {
    // TODO: implement initState
    isFavorite = favoriteViewModel.checkFavoriteItem(name: loginViewModel.seriesDetailAllData[widget.keyValue]![widget.index!].name,dataType: 'favoriteSeries');
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return Container(
          height: Get.size.height*0.4,
          width: Get.size.width,
          color: AppColors.greyColor.withOpacity(0.3),
          child: Stack(
            children: [
              SizedBox(
                  height: Get.size.height*0.4,
                  width: Get.size.width,
                  child: ImageCustomWidget(
                    url:loginViewModel.seriesDetailAllData[widget.keyValue]==null?"":loginViewModel.seriesDetailAllData[widget.keyValue]![widget.index!].logo.toString(),
                    errorIcon: "series_icon",
                    boxFit: BoxFit.cover,
                  )
              ),
              Container(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [
                        0.2,
                        0.5,
                        0.7,
                      ],
                      colors: [
                        AppColors.blackColor.withOpacity(0.7),
                        AppColors.blackColor.withOpacity(0.0),
                        AppColors.blackColor.withOpacity(0.7),
                      ],
                    )
                ),
              ),
              Positioned(
                top: 16.0,
                left: 16.0,
                right: 16.0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SmallButtonCustomWidget(
                      icon: 'back_icon',
                      height: 30.0,
                      bgColor: AppColors.whiteColor.withOpacity(0.2),
                      width: 30.0,
                      iconColor: AppColors.whiteColor,
                      onTap: () {
                        Get.back();
                      },
                    ),
                    SmallButtonCustomWidget(
                      icon: 'favorite_small_filled_icon',
                      height: 30.0,
                      addBg: true,
                      bgColor: AppColors.whiteColor.withOpacity(0.2),
                      width: 30.0,
                      iconColor: isFavorite!?AppColors.primaryColor:AppColors.whiteColor,
                      onTap: () {
                        favoriteViewModel.addOrRemoveFromFavorites(
                            key: widget.keyValue,
                            index: widget.index!,
                            name: loginViewModel.seriesDetailAllData[widget.keyValue]![widget.index!].name,
                            type: 'series',
                            dataType: 'favoriteSeries',
                            context: context,
                            action: isFavorite!?"Remove":"Add"
                        );

                        setState(() {
                          isFavorite=!isFavorite!;
                        });
                      },
                    ),

                  ],
                ),
              ),
              Positioned(
                bottom: 16.0,
                left:18.0,
                right: 18.0,
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(loginViewModel.seriesDetailAllData[widget.keyValue]==null?"":loginViewModel.seriesDetailAllData[widget.keyValue]![widget.index!].name
                              ,style: const TextStyle(color: AppColors.whiteColor,fontSize: 16,fontFamily: 'youtubeSansBold'),maxLines: 2,overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                    // loginViewModel.seriesDetailAllData[widget.keyValue]![widget.index!].trailerVideos.isEmpty?const Offstage():const SizedBox(width: 20,),
                    // loginViewModel.seriesDetailAllData[widget.keyValue]![widget.index!].trailerVideos.isEmpty?const Offstage():Container(
                    //   height: 36,
                    //   width: 90,
                    //   decoration: BoxDecoration(
                    //       border: Border.all(color: AppColors.greyColor),
                    //       borderRadius: BorderRadius.circular(60.0)
                    //   ),
                    //   child: Row(
                    //     mainAxisAlignment: MainAxisAlignment.center,
                    //     crossAxisAlignment: CrossAxisAlignment.center,
                    //     children: [
                    //       SvgPicture.asset('assets/icons/trailer_play_icon.svg',colorFilter: ColorFilter.mode(AppColors.whiteColor, BlendMode.srcIn)),
                    //       const SizedBox(width: 8.0,),
                    //       const Text("Trailer",style: TextStyle(fontSize: 14,color: AppColors.whiteColor,fontFamily: 'youtubeSansSemiBold'),)
                    //     ],
                    //   ),
                    // )
                  ],
                ),
              ),

            ],
          )
      );
    });
  }
}
