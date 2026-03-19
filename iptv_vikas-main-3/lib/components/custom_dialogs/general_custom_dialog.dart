// ignore_for_file: file_names

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../src/colors/colors.dart';
import '../button_custom_widget.dart';

void customGeneralDialog({title,subTitle,cancelButtonText,okButtonText,onTapOkButton,context}){
  Get.defaultDialog(
    onWillPop: () async{
      return true;
    },
    titlePadding: EdgeInsets.zero,
    contentPadding: const EdgeInsets.fromLTRB(16.0, 22.0, 16.0, 22.0),
    backgroundColor: AppColors.backgroundColor,
    content: SizedBox(
      width: 250.0,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text("$title",style: const TextStyle(fontSize: 16.0,fontFamily: 'youtubeSansBold',color: AppColors.whiteColor),),
          const SizedBox(height: 20.0),
          Text("$subTitle",style: const TextStyle(fontSize: 12.0,fontFamily: 'youtubeSansMedium',color: AppColors.whiteColor),),
          const SizedBox(height: 30.0),
          Row(
            children: [
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.greyColor,
                  title: '$cancelButtonText',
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
                  title: '$okButtonText',
                  onTap: onTapOkButton,
                ),
              ),
            ],
          )
        ],
      ),
    ),
  );
}