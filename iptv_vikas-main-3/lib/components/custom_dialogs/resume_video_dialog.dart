import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';

import '../../src/colors/colors.dart';
import '../button_custom_widget.dart';

VideoPlayerViewModel videoPlayerViewModel = Get.find();


void resumeVideoDialog({name,videoPath,duration,String? httpReferrer,String? httpUserAgent}){

  Get.defaultDialog(
    onWillPop: () async {
      return false;
    },
    barrierDismissible: false,
    titlePadding: EdgeInsets.zero,
    contentPadding: const EdgeInsets.fromLTRB(16.0, 22.0, 16.0, 22.0),
    backgroundColor: AppColors.greyColor.withOpacity(0.2),
    content: SizedBox(
      width:250.0,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text("$name",style: const TextStyle(fontSize: 16.0,fontFamily: 'youtubeSansBold',color: AppColors.whiteColor),overflow: TextOverflow.ellipsis)),
              InkWell(
                  onTap: (){
                    Get.back();
                    Future.delayed(const Duration(milliseconds: 300),() {
                      SystemChrome.setPreferredOrientations([
                        DeviceOrientation.portraitUp,
                      ]).then((value){

                        Future.delayed(const Duration(milliseconds: 600),() {
                          SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
                          Get.back();
                        },);
                      });
                    },);
                  },
                  child: const Icon(Icons.close,color: AppColors.whiteColor,))
            ],
          ),
          const SizedBox(height: 20.0),
          const Text("Do you wish to resume from where you stopped?",style: TextStyle(fontSize: 12.0,fontFamily: 'youtubeSansMedium',color: AppColors.whiteColor),),
          const SizedBox(height: 30.0),
          Row(
            children: [
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.greyColor,
                  title: 'Start Over',
                  onTap: (){
                    Get.back();
                    videoPlayerViewModel.checkResume.value = true;
                    videoPlayerViewModel.initializeVideoPlayer(videoUrl: videoPath, httpReferrer: httpReferrer, httpUserAgent: httpUserAgent);
                  },
                ),
              ),
              const SizedBox(width: 16.0),
              Expanded(
                child: ButtonCustomWidget(
                  height: 40,
                  buttonColor: AppColors.primaryColor,
                  title: 'Resume',
                  onTap: (){
                    Get.back();
                    videoPlayerViewModel.checkResume.value = true;
                    videoPlayerViewModel.initializeVideoPlayer(videoUrl: videoPath,duration: duration, httpReferrer: httpReferrer, httpUserAgent: httpUserAgent);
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