import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/premium_view_model.dart';

import '../routes/app_pages.dart';

class ConnectivityViewModel extends GetxController {
  LoginViewModel get loginViewModel => Get.find<LoginViewModel>();
  PremiumViewModel get premiumViewModel => Get.find<PremiumViewModel>();

  RxBool internetConnectivity = false.obs;

  checkInternetConnectivity(context) {
    Connectivity().checkConnectivity().then((result) {
      print(result);
      if (result.contains(ConnectivityResult.none)) {
        internetConnectivity.value = false;
        loginViewModel.checkLoginStatus(context);
      } else {
        internetConnectivity.value = true;
      }
    });

    Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> result) {
      if (result.contains(ConnectivityResult.none)) {
        internetConnectivity.value = false;
      } else {
        internetConnectivity.value = true;
        print("=======1=====1====== ${premiumViewModel.removeAds.value}");
        if (!premiumViewModel.removeAds.value) {
          Get.toNamed(Routes.premiumView);
        } else {}
        // if(generalController.isVideoPlayerOpen.value){
        //   if(!videoController.videoPlayerController!.value.isInitialized){
        //     videoController.internetConnectionError.value = false;
        //     if(videoController.nextPlayData.isEmpty){
        //       final sliderVal = videoController.sliderValue.value.toInt();
        //       videoController.videoPlayerController!.initialize().then((value){
        //         videoController.movieOrSeriesDuration.value = videoController.videoPlayerController!.value.duration.inSeconds.toDouble();
        //         videoController.videoPlayerController!.seekTo(Duration(
        //             milliseconds: sliderVal *
        //                 Duration.millisecondsPerSecond));
        //         videoController.videoPlayerController!.play();
        //       });
        //     }
        //     else{
        //       videoController.initialize(videoPath: videoController.nextPlayData[0][0], videoPosition : videoController.nextPlayData[0][1], type:videoController.nextPlayData[0][2], currentIndex:videoController.nextPlayData[0][3], dataList:videoController.nextPlayData[0][4], name:videoController.nextPlayData[0][5], context:videoController.nextPlayData[0][6], imdbID:videoController.nextPlayData[0][7]);
        //     }
        //
        //   }
        // }
      }
    });
  }
}
