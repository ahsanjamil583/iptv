import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../components/button_custom_widget.dart';
import '../../routes/app_pages.dart';
import '../../services/notification/notification_service.dart';
import '../../src/colors/colors.dart';
import '../../src/strings/strings.dart';
import '../../view_models/firebase_event_view_model.dart';

class AuthMainView extends StatefulWidget {
  const AuthMainView({super.key});

  @override
  State<AuthMainView> createState() => _AuthMainViewState();
}

class _AuthMainViewState extends State<AuthMainView> {

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  var argument = Get.arguments;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'login_main_screen');
    NotificationService.instance.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SizedBox(
          height: Get.size.height,
          width: Get.size.width,
          child: Stack(
            children: [
              backgroundImageWidget(),
              Positioned(
                top: 16.0,
                right: 16.0,
                child: argument['showBackButton']?backButton():Offstage(),
              ),
              Positioned(
                bottom: 50.0,
                left: 16.0,
                right: 16.0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    appNameWidget(),
                    const SizedBox(height: 16.0,),
                    tagLineTextWidget(),
                    const SizedBox(height: 40.0,),
                    ButtonCustomWidget(
                      height: 50.0,
                      title: AppStrings.addYourXtreamCode(context),
                      buttonColor: AppColors.primaryColor,
                      onTap: (){
                        Get.toNamed(Routes.addApiView);
                      },
                    ),
                    const SizedBox(height: 12.0,),
                    ButtonCustomWidget(
                      height: 50.0,
                      title: AppStrings.loadYourM3UPlaylist(context),
                      buttonColor: AppColors.primaryColor,
                      onTap: (){
                        Get.toNamed(Routes.loadM3uView);
                      },
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget appNameWidget(){
    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        children: [
          TextSpan(
            text: '${AppStrings.quick(context)} ',
            style: const TextStyle(color: AppColors.primaryColor,fontSize: 24,fontWeight: FontWeight.normal,fontFamily: 'gimbal'),
          ),
          TextSpan(
            text: '${AppStrings.iptvPlayer(context)} ',
            style: const TextStyle(color: AppColors.whiteColor,fontSize: 28,fontFamily: 'youtubeSansBold'),
          ),
        ],
      ),
    );
  }

  Widget backButton(){
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: (){
        Get.back();
      },
      child: Container(
        height: 30,
        width: 45,
        decoration: BoxDecoration(
          border: Border.all(
            width: 1,
            color: AppColors.greyColor,
          ),
          borderRadius: const BorderRadius.all(Radius.circular(50.0)),
        ),
        child: SvgPicture.asset('assets/icons/back_arrow_icon.svg'),
      ),
    );
  }

  Widget tagLineTextWidget(){
    return Text(AppStrings.tagLine(context),style: const TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansMedium'),maxLines: 2,textAlign: TextAlign.center,);
  }

  Widget backgroundImageWidget(){
    return Image.asset('assets/images/bg_img.png',fit: BoxFit.fitWidth,);
  }
}
