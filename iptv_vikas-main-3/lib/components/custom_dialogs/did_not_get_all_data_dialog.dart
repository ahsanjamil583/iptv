import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/view_models/connectivity_view_model.dart';

import '../../src/colors/colors.dart';
import '../../view_models/login_view_model.dart';
import '../button_custom_widget.dart';

ConnectivityViewModel connectivityViewModel = Get.find();

LoginViewModel loginViewModel = Get.find();

void didNotGetAllDataDialog(){
  Get.defaultDialog(
    onWillPop: () async {
      return false;
    },
    barrierDismissible: false,
    titlePadding: EdgeInsets.zero,
    contentPadding: const EdgeInsets.fromLTRB(16.0, 22.0, 16.0, 22.0),
    backgroundColor: AppColors.greyColor.withOpacity(0.3),
    content: SizedBox(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text("Unable to get Data",style: const TextStyle(fontSize: 16.0,fontFamily: 'youtubeSansBold',color: AppColors.whiteColor),),
          const SizedBox(height: 20.0),
          Text("Please check your internet connection or subscription",style: const TextStyle(fontSize: 12.0,fontFamily: 'youtubeSansMedium',color: AppColors.whiteColor),textAlign: TextAlign.center,),
          const SizedBox(height: 30.0),
          Row(
            children: [
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.greyColor,
                  title: 'Cancel',
                  onTap: (){
                    Get.back();
                  },
                ),
              ),
              const SizedBox(width: 16.0),
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.primaryColor,
                  title: 'Retry',
                  onTap: (){
                    if(connectivityViewModel.internetConnectivity.value){
                      Get.back();
                      loginViewModel.forceRefreshAllData(
                        url: loginViewModel.userProfileInformation.value!.url,
                        userName: loginViewModel.userProfileInformation.value!.userName,
                        password: loginViewModel.userProfileInformation.value!.password,

                      );
                    }
                    else{
                      showToast(title: "No internet connection",type: "Error");
                    }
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