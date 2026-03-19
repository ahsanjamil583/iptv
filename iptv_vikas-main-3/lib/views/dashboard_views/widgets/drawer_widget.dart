import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/custom_dialogs/general_custom_dialog.dart';
import '../../../models/custom_models/user_profile_data_models/user_profile_data_model.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../src/constants/constants.dart';
import '../../../src/strings/strings.dart';
import '../../../view_models/firebase_event_view_model.dart';
import '../../../view_models/user_account_detail_model.dart';

class DrawerWidget extends StatefulWidget {
  const DrawerWidget({super.key});

  @override
  State<DrawerWidget> createState() => _DrawerWidgetState();
}

class _DrawerWidgetState extends State<DrawerWidget> {

  LoginViewModel loginViewModel = Get.find();

  UserAccountDetailViewModel userAccountDetailViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.sizeOf(context).width,
      backgroundColor: AppColors.backgroundColor,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                accountInfoAndBackButtonWidget(),
                const SizedBox(height: 16.0,),
                tileWidget(
                  title: AppStrings.manageProfile(context),
                  icon: 'manage_profile_icon',
                  onTap: (){
                    Get.back();
                    Get.toNamed('/profileView' , arguments: ['Manage Profile',loginViewModel.userProfileInformation.value!.name]);
                  }
                ),
                const SizedBox(height: 16.0,),
                tileWidget(
                    title: AppStrings.switchProfile(context),
                    icon: 'switch_profile_icon',
                    onTap: (){
                      Get.back();
                      Get.toNamed('/switchProfile' , arguments: ['Switch Profile',loginViewModel.userProfileInformation.value!.name]);
                    }
                ),
                const SizedBox(height: 16.0,),
                generalSettingsWidget(context),
                const SizedBox(height: 16.0,),
                otherSettingsWidget(context)
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget accountInfoAndBackButtonWidget(){
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  loginViewModel.userProfileInformation.value!.userName,
                  style: const TextStyle(
                      color: AppColors.primaryColor,
                      fontSize: 26,
                      fontFamily: 'youtubeSansBold'),
                  overflow: TextOverflow.ellipsis),
              userAccountDetailViewModel.userAccountDetail.value==null?const Offstage():Text(
                  "Expiry Date: ${userAccountDetailViewModel.userAccountDetail.value!.expiryDate}",
                  style: const TextStyle(
                      color: AppColors.greyColor,
                      fontSize: 14,
                      fontFamily: 'youtubeSansSemiBold'),
                  overflow: TextOverflow.ellipsis),
              userAccountDetailViewModel.userAccountDetail.value==null?const Offstage():Text(
                  "Connections: ${userAccountDetailViewModel.userAccountDetail.value!.activeConnections}/${userAccountDetailViewModel.userAccountDetail.value!.maxConnections}",
                  style: const TextStyle(
                      color: AppColors.greyColor,
                      fontSize: 14,
                      fontFamily: 'youtubeSansSemiBold'),
                  overflow: TextOverflow.ellipsis)
            ],
          ),
        ),
        const SizedBox(width: 16.0,),
        backButtonWidget()
      ],
    );
  }

  Widget backButtonWidget(){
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

  Widget generalSettingsWidget(BuildContext context){
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Text(
            AppStrings.general(context),
            style: TextStyle(
                color: AppColors.greyColor,
                fontSize: 14,
                fontFamily: 'youtubeSansSemiBold'),
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8.0,),
        tileWidget(
            title: AppStrings.favorites(context),
            icon: 'favorites_icon',
            onTap: (){
              Get.back();
                Get.toNamed(Routes.favoriteView);
            }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.settings(context),
            icon: 'setting_icon',
            onTap: (){
              Get.back();
              Get.toNamed('/settingView');
            }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.forceRefreshData(context),
            icon: 'force_refresh_icon',
          onTap: (){
              Get.back();
              loginViewModel.forceRefreshAllData(
                  url: loginViewModel.userProfileInformation.value!.url,
                  userName: loginViewModel.userProfileInformation.value!.userName,
                  password: loginViewModel.userProfileInformation.value!.password,

              );
          }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.epg(context),
            icon: 'epg_icon',
            onTap: (){
              Get.back();
              Get.toNamed(Routes.liveTvEpgView);
            }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.multiScreen(context),
            icon: 'multi_screen_icon',
            onTap: (){
              Get.back();
              Get.toNamed(Routes.multiScreenView,arguments: ["multiScreen", ""]);
            }
        ),
      ],
    );
  }

  Widget otherSettingsWidget(BuildContext context){
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
         Text(
            AppStrings.otherSettings(context),
            style: TextStyle(
                color: AppColors.greyColor,
                fontSize: 14,
                fontFamily: 'youtubeSansSemiBold'),
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 8.0,),
        tileWidget(
            title: AppStrings.privacyPolicy(context),
            icon: 'privacy_policy_icon',
            onTap: () async {
              await launchUrl(
              Uri.parse("${Constants.privacyUrl}"),
              mode: LaunchMode.externalApplication);
            }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.ourApps(context),
            icon: 'our_apps_icon',
            onTap: () async {
              await launchUrl(
                  Uri.parse("${Constants.moreAppsUrl}"),
                  mode: LaunchMode.externalApplication);
            }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.shareApp(context),
            icon: 'share_app_icon',
            onTap: () async {
              //firebaseEventViewModel.firebaseCustomEvent(screenName: 'share_app_button');
              await launchUrl(
                  Uri.parse("${Constants.shareUrl}"),
                  mode: LaunchMode.externalApplication);
            }
        ),
        const SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.rateUs(context),
            icon: 'rate_us_icon',
          onTap: () async {
            final InAppReview inAppReview = InAppReview.instance;

            if (await inAppReview.isAvailable()) {
              inAppReview.requestReview();
            }
          }
        ),
         SizedBox(height: 16.0,),
        tileWidget(
            title: AppStrings.logout(context),
            icon: 'logout_icon',
            onTap: (){
              Get.back();
              customGeneralDialog(
                  title: AppStrings.logout(context),
                  subTitle: AppStrings.logoutSubTitle(context),
                  cancelButtonText: AppStrings.cancel(context),
                  okButtonText: AppStrings.logout(context),
                  context: context,
                  onTapOkButton: () async {
                    Get.back();
                    await loginViewModel.logoutCurrentProfile();
                    loginViewModel.resetAllControllerValue();
                    Get.offAllNamed('/profileView' ,arguments: ['','']);

                  });
            }
        ),
        const SizedBox(height: 16.0,),
      ],
    );
  }

  Widget tileWidget({title,icon,onTap,}){
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 12.0),
        child: Row(
          children: [
            SvgPicture.asset('assets/icons/drawer_icons/$icon.svg'),
            const SizedBox(width: 10.0,),
            Expanded(
              child: Text(
                  "$title",
                  style: const TextStyle(
                      color: AppColors.whiteColor,
                      fontSize: 14,
                      fontFamily: 'youtubeSansSemiBold'),
              ),
            ),
            const SizedBox(width: 10.0,),
            SvgPicture.asset('assets/icons/forward_icon.svg'),
          ],
        )
      ),
    );
  }
}
