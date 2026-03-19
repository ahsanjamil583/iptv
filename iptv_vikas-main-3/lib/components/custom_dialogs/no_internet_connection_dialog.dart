
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:open_settings_plus/core/open_settings_plus.dart';

import '../../src/colors/colors.dart';
import '../button_custom_widget.dart';

void noInternetConnectionDialog(context){
  Get.defaultDialog(
    onWillPop: () async {
      return false;
    },
    barrierDismissible: false,
    titlePadding: EdgeInsets.zero,
    contentPadding: const EdgeInsets.fromLTRB(16.0, 22.0, 16.0, 22.0),
    backgroundColor: AppColors.greyColor.withOpacity(0.2),
    content: SizedBox(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text("No internet connection",style: const TextStyle(fontSize: 16.0,fontFamily: 'youtubeSansBold',color: AppColors.whiteColor)),
          const SizedBox(height: 20.0),
          Text("Please check your internet connection and try again.",style: const TextStyle(fontSize: 12.0,fontFamily: 'youtubeSansMedium',color: AppColors.whiteColor),textAlign: TextAlign.center,),
          const SizedBox(height: 30.0),
          Row(
            children: [
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.greyColor,
                  title: 'Open Settings',
                  onTap: (){
                    Get.back();
                    OpenSettingsPlusAndroid settings = OpenSettingsPlusAndroid();
                    settings.wifi();
                  },
                ),
              ),
              const SizedBox(width: 16.0),
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.primaryColor,
                  title: 'Ok',
                  onTap: (){
                    Get.back();
                  },
                ),
              ),
            ],
          )
        ],
      ),
    ),
  );
}