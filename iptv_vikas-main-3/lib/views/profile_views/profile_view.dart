import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/view_models/connectivity_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../components/button_custom_widget.dart';
import '../../components/custom_dialogs/general_custom_dialog.dart';
import '../../components/custom_dialogs/no_internet_connection_dialog.dart';
import '../../components/small_button_custom_widget.dart';
import '../../models/custom_models/favorites_data_models/profile_favorite_model.dart';
import '../../models/custom_models/resume_video_models/profile_resume_video_model.dart';
import '../../models/custom_models/setting_models/settings_model.dart';
import '../../models/custom_models/user_profile_data_models/user_profile_data_model.dart';
import '../../routes/app_pages.dart';
import '../../src/colors/colors.dart';
import '../../src/strings/strings.dart';
import '../../view_models/firebase_event_view_model.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {

  var arguments = Get.arguments;

  ConnectivityViewModel connectivityViewModel = Get.find();

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'profile_screen');

    final isFromSplash = arguments.isNotEmpty && arguments[0] == "From Splash";

    if (!connectivityViewModel.internetConnectivity.value) {
      if (isFromSplash) {
        loginViewModel.logoutAllProfiles();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          noInternetConnectionDialog(context);
        });
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            appBarWidget(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleAndSubTitleTextWidget(context),
                    const SizedBox(height: 16.0,),
                    profileListWidget()
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.0,),
            ButtonCustomWidget(
              height: 50.0,
              title:   AppStrings.addProfile(context),
              buttonColor: AppColors.primaryColor,
              onTap: (){
                Get.toNamed(Routes.authMainView,arguments: {'showBackButton':true});
              },
            ),
            SizedBox(height: 16.0,),
          ],
        ),
      ),
    );
  }
  Widget appBarWidget() {
    final isManageProfile = arguments.isNotEmpty && arguments[0] == 'Manage Profile';

    return Padding(
      padding: const EdgeInsets.fromLTRB(8.0, 16.0, 8.0, 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          isManageProfile
              ? SmallButtonCustomWidget(
            icon: 'back_icon',
            height: 40.0,
            width: 40.0,
            iconColor: AppColors.whiteColor,
            onTap: () {
              Get.back();
            },
          )
              : const Offstage(),
          isManageProfile ? const SizedBox(width: 10.0) : const Offstage(),
           Expanded(
            child: Text(
              AppStrings.manageProfile(context),
              maxLines: 1,
              textAlign: TextAlign.start,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 22, color: AppColors.whiteColor, fontFamily: 'youtubeSansBold'),
            ),
          ),
        ],
      ),
    );
  }

  Widget titleAndSubTitleTextWidget(BuildContext context) {
    return  Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.profile(context),
          maxLines: 1,
          textAlign: TextAlign.start,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 16,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
        ),
        Text(AppStrings.welcomeBack(context),
          maxLines: 1,
          textAlign: TextAlign.start,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 14,color: AppColors.primaryColor,fontFamily: 'youtubeSansSemiBold'),
        )
      ],
    );
  }

  Widget noDataAvailableWidget(){
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(height: 10.0,),
         Text(  AppStrings.noDataAvailable(context),style: TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'),),
      ],
    );
  }

  Widget profileListWidget(){
    return Expanded(
      child: ValueListenableBuilder<Box>(
          valueListenable: Hive.box<UserProfileDataModel>("profiles").listenable(),
          builder: (context,  items, _) {
            return
              items.isEmpty
                  ?  Center(child: noDataAvailableWidget())
                  :
              ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: items.keys.length,
                itemBuilder: (context, index) {
                  UserProfileDataModel profileModel=items.getAt(index);
                  return profileCardWidget(
                    name: profileModel.name,
                    url: profileModel.loginType=="api"?profileModel.url:profileModel.fullUrl,
                    onTap: (){
                      if(profileModel.name!=arguments[1]){

                        loginViewModel.logoutAllProfiles();

                        loginViewModel.userProfileInformation.value = profileModel;

                        if(loginViewModel.userProfileInformation.value!.loginType=="api"){
                          loginViewModel.loginStatusApiCalling(
                            name: loginViewModel.userProfileInformation.value!.name,
                            userName: loginViewModel.userProfileInformation.value!.userName,
                            password: loginViewModel.userProfileInformation.value!.password,
                            hostUrl: loginViewModel.userProfileInformation.value!.url,
                            fullUrl: loginViewModel.userProfileInformation.value!.fullUrl,
                            loginType: 'api',
                          );
                        }
                        else{
                          loginViewModel.loginWithM3uUrl(
                            name: loginViewModel.userProfileInformation.value!.name,
                            fullUrl: loginViewModel.userProfileInformation.value!.fullUrl,
                            newProfile: false
                          );
                        }
                      }
                      else{
                        showToast(title:   AppStrings.profileAlreadyLoggedIn(context),type: "Error");
                      }
                    },
                    onTapDelete: (){
                      customGeneralDialog(
                          title:   AppStrings.deleteProfile(context),
                          subTitle:   AppStrings.wantToDeleteProfile(context),
                          cancelButtonText:   AppStrings.cancel(context),
                          okButtonText:   AppStrings.delete(context),
                          context: context,
                          onTapOkButton: (){
                            if(profileModel.name==arguments[1]){
                              setState(() {
                                arguments[0]='';
                              });
                            }


                            var profileBox =  Hive.box<UserProfileDataModel>('profiles');
                            var profileIndex=profileBox.keys.toList().indexOf(profileModel.name);
                            if(profileIndex>=0){
                              profileBox.deleteAt(profileIndex);
                              profileBox.compact();
                            }

                            var favoriteMoviesBox =  Hive.box<ProfileFavoriteModel>('favoriteMovies');
                            var favoriteMoviesBoxIndex=favoriteMoviesBox.keys.toList().indexOf(profileModel.name);
                            if(favoriteMoviesBoxIndex>=0){
                              favoriteMoviesBox.deleteAt(favoriteMoviesBoxIndex);
                              favoriteMoviesBox.compact();
                            }


                            var favoriteSeriesBox =  Hive.box<ProfileFavoriteModel>('favoriteSeries');
                            var favoriteSeriesBoxIndex=favoriteSeriesBox.keys.toList().indexOf(profileModel.name);
                            if(favoriteSeriesBoxIndex>=0){
                              favoriteSeriesBox.deleteAt(favoriteSeriesBoxIndex);
                              favoriteSeriesBox.compact();
                            }

                            var favoriteLiveTvBox =  Hive.box<ProfileFavoriteModel>('favoriteLiveTv');
                            var favoriteLiveTvBoxIndex=favoriteLiveTvBox.keys.toList().indexOf(profileModel.name);
                            if(favoriteLiveTvBoxIndex>=0){
                              favoriteLiveTvBox.deleteAt(favoriteLiveTvBoxIndex);
                              favoriteLiveTvBox.compact();
                            }

                            var settingsBox =  Hive.box<SettingsModel>('settings');
                            var settingsBoxIndex=settingsBox.keys.toList().indexOf(profileModel.name);
                            if(settingsBoxIndex>=0){
                              settingsBox.deleteAt(settingsBoxIndex);
                              settingsBox.compact();
                            }

                            var resumeVideoBox =  Hive.box<ProfileResumeVideoModel>('continueWatchingMovies');
                            var resumeVideoBoxIndex=resumeVideoBox.keys.toList().indexOf(profileModel.name);
                            if(resumeVideoBoxIndex>=0){
                              resumeVideoBox.deleteAt(resumeVideoBoxIndex);
                              resumeVideoBox.compact();
                            }

                            Get.back();

                          }
                      );
                    }
                  );
                },);
          }
      ),
    );
  }

  Widget profileCardWidget({onTap,name,url,onTapDelete,onTapEdit}){
    return InkWell(
      hoverColor: Colors.transparent,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      onTap: onTap,
      child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5.0),
          padding: const EdgeInsets.symmetric(horizontal: 16.0,vertical: 16.0),
          decoration:const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(16.0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("$name",maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 16.0,fontFamily: 'youtubeSansSemiBold',color: AppColors.whiteColor),),
                    Text("$url",maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 12.0,fontFamily: 'youtubeSansSemiBold',color: AppColors.greyColor),),
                  ],
                ),
              ),
              const SizedBox(width: 10.0,),
              Row(
                children: [
                  InkWell(
                    hoverColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    onTap: onTapDelete,
                    child: SizedBox(
                      height: 40.0,
                      width: 40.0,
                      child: SvgPicture.asset('assets/icons/delete_icon.svg',fit: BoxFit.scaleDown,),
                    ),
                  ),
                  // InkWell(
                  //   hoverColor: Colors.transparent,
                  //   splashColor: Colors.transparent,
                  //   highlightColor: Colors.transparent,
                  //   focusColor: Colors.transparent,
                  //   onTap: onTapEdit,
                  //   child: SizedBox(
                  //     height: 40.0,
                  //     width: 40.0,
                  //     child: SvgPicture.asset('assets/icons/edit_icon.svg',fit: BoxFit.scaleDown,),
                  //   ),
                  // )
                ],
              )
            ],
          )
      ),
    );
  }
}
