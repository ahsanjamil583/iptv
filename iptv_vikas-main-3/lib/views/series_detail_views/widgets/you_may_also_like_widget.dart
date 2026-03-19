import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/login_view_model.dart';

LoginViewModel loginViewModel = Get.find();

class YouMayAlsoLikeWidget extends StatelessWidget {
  final String? keyValue;
  const YouMayAlsoLikeWidget({super.key,this.keyValue});

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return SizedBox(
        width: Get.size.width,
        height: 225.0,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("You May Also Like",style: TextStyle(fontSize: 16,color: AppColors.primaryColor,fontFamily: 'youtubeSansBold'),),
            const SizedBox(height: 20.0,),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: loginViewModel.seriesDetailAllData[keyValue]!.length,
                itemBuilder: (context, index) {
                  return Row(
                    children: [
                      cardWidget(
                        name: loginViewModel.seriesDetailAllData[keyValue]![index].name.toString(),
                        index: index,
                        onTap: () async {
                          Get.back();
                          Get.toNamed(Routes.seriesDetailView,arguments: [keyValue,index,]);
                        },
                      ),
                      const SizedBox(width: 10.0,),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget cardWidget({onTap,index,name}){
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
                  width: 110,
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(16.0),
                      child: ImageCustomWidget(url:loginViewModel.seriesDetailAllData[keyValue]![index!].logo.toString(), errorIcon: "series_icon",boxFit: BoxFit.cover,)
                  ),
                ),
                Positioned(
                  top: 5.0,
                  right: 10.0,
                  child: SmallButtonCustomWidget(
                    icon: 'favorite_small_icon',
                    height: 30.0,
                    addBg: true,
                    bgColor: AppColors.whiteColor.withOpacity(0.2),
                    width: 30.0,
                    iconColor: AppColors.whiteColor,
                    onTap: () {
                    },
                  ),
                )
              ],
            ),
          ),
          const SizedBox(height: 10.0,),
          SizedBox( width: 110,child: Text(name,maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 12,color: AppColors.whiteColor,fontFamily: 'youtubeSansSemiBold'))),
          const SizedBox(height: 10.0,),
        ],
      ),
    );
  }
}
