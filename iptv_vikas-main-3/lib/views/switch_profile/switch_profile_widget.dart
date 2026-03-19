import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/src/strings/strings.dart';
import 'package:quick_iptv_player/view_models/connectivity_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../components/custom_dialogs/no_internet_connection_dialog.dart';
import '../../components/small_button_custom_widget.dart';
import '../../models/custom_models/user_profile_data_models/user_profile_data_model.dart';
import '../../src/colors/colors.dart';
import '../../view_models/firebase_event_view_model.dart';

class SwitchProfileWidget extends StatefulWidget {
  const SwitchProfileWidget({super.key});

  @override
  State<SwitchProfileWidget> createState() => _SwitchProfileWidgetState();
}

class _SwitchProfileWidgetState extends State<SwitchProfileWidget> {
  var arguments = Get.arguments;

  ConnectivityViewModel connectivityViewModel = Get.find();

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    // TODO: implement initState

    WidgetsBinding.instance.addPostFrameCallback((_) {
      firebaseEventViewModel.firebaseCustomEvent(screenName: 'switch_profile');
    });
    if (!connectivityViewModel.internetConnectivity.value) {
      if (arguments[0] == "From Splash") {
        loginViewModel.logoutAllProfiles();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          noInternetConnectionDialog(context);
        });
      }
    }
    super.initState();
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
                    // titleAndSubTitleTextWidget(),
                    const SizedBox(
                      height: 16.0,
                    ),
                    profileListWidget()
                  ],
                ),
              ),
            ),
            /* SizedBox(
              height: 16.0,
            ),
            ButtonCustomWidget(
              height: 50.0,
              title: "Add Profile",
              buttonColor: AppColors.primaryColor,
              onTap: () {
                Get.toNamed(Routes.authMainView,
                    arguments: {'showBackButton': true});
              },
            ),*/
            SizedBox(
              height: 16.0,
            ),
          ],
        ),
      ),
    );
  }

  Widget appBarWidget() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8.0, 16.0, 8.0, 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          arguments[0] == 'Switch Profile'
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
          arguments[0] == 'Switch Profile'
              ? const SizedBox(width: 10.0)
              : const Offstage(),
           Expanded(
              child: Text(
            AppStrings.switchProfile(context),
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 22,
                color: AppColors.whiteColor,
                fontFamily: 'youtubeSansBold'),
          )),
        ],
      ),
    );
  }

  Widget titleAndSubTitleTextWidget() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Profile",
          maxLines: 1,
          textAlign: TextAlign.start,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 16,
              color: AppColors.whiteColor,
              fontFamily: 'youtubeSansBold'),
        ),
        Text(
          "Welcome Back",
          maxLines: 1,
          textAlign: TextAlign.start,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 14,
              color: AppColors.primaryColor,
              fontFamily: 'youtubeSansSemiBold'),
        )
      ],
    );
  }

  Widget noDataAvailableWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(
          height: 10.0,
        ),
        const Text(
          "No Data Available",
          style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSansSemiBold'),
        ),
      ],
    );
  }

  Widget profileListWidget() {
    return Expanded(
      child: ValueListenableBuilder<Box>(
          valueListenable:
              Hive.box<UserProfileDataModel>("profiles").listenable(),
          builder: (context, items, _) {
            return items.isEmpty
                ? Center(child: noDataAvailableWidget())
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.keys.length,
                    itemBuilder: (context, index) {
                      UserProfileDataModel profileModel = items.getAt(index);
                      return profileCardWidget(
                        name: profileModel.name,
                        url: profileModel.loginType == "api"
                            ? profileModel.url
                            : profileModel.fullUrl,
                        onTap: () {
                          final currentProfileName = arguments[1];

                          if (profileModel.name != currentProfileName) {
                            Future.microtask(() {
                              loginViewModel.logoutAllProfiles();

                              // Reset all loaded data + "ready" flags so the new profile
                              // always triggers a fresh fetch in LiveTvView.initState().
                              // Without this, gotLiveTvData stays true from the previous
                              // session (e.g. M3U) and the Xtream API fetch is skipped.
                              loginViewModel.liveTvDetailAllData.clear();
                              loginViewModel.epgData.clear();
                              loginViewModel.moviesDetailAllData.clear();
                              loginViewModel.seriesDetailAllData.clear();
                              loginViewModel.gotLiveTvData.value = false;
                              loginViewModel.gotMoviesData.value = false;
                              loginViewModel.gotSeriesData.value = false;
                              loginViewModel.gettingLiveTvData.value = false;
                              loginViewModel.gettingMoviesData.value = false;
                              loginViewModel.gettingSeriesData.value = false;
                              loginViewModel.liveTvLinearProgressValue.value = 0;

                              loginViewModel.userProfileInformation.value =
                                  profileModel;

                              if (profileModel.loginType == "api") {
                                loginViewModel.loginStatusApiCalling(
                                  name: profileModel.name,
                                  userName: profileModel.userName,
                                  password: profileModel.password,
                                  hostUrl: profileModel.url,
                                  fullUrl: profileModel.fullUrl,
                                  loginType: 'api',
                                );
                              } else {
                                loginViewModel.loginWithM3uUrl(
                                  name: profileModel.name,
                                  fullUrl: profileModel.fullUrl,
                                  newProfile: false,
                                );
                              }
                            });
                          } else {
                            showToast(
                                title: "Profile already logged in.",
                                type: "Error");
                          }
                        },
                        loginStatus: profileModel.loginStatus,
                      );
                    },
                  );
          }),
    );
  }

  Widget profileCardWidget(
      {onTap, name, url, onTapDelete, onTapEdit, loginStatus}) {
    return InkWell(
      hoverColor: Colors.transparent,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      onTap: onTap,
      child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5.0),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(16.0)),
            color: AppColors.darkGreyColor,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                backgroundColor: Colors.white, // Set background color
                radius: 20,
                child: SvgPicture.asset(
                  'assets/icons/user_icon.svg',
                  width: 18, // Adjust size
                  height: 18,
                  fit: BoxFit.cover,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "$name",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16.0,
                          fontFamily: 'youtubeSansSemiBold',
                          color: AppColors.titleColor),
                    ),
                    Text(
                      "$url",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12.0,
                          fontFamily: 'youtubeSansSemiBold',
                          color: AppColors.subTitleColor),
                    ),
                  ],
                ),
              ),
              Obx(() {
                final selectedName =
                    loginViewModel.userProfileInformation.value?.name;
                return selectedName == name
                    ? SvgPicture.asset('assets/icons/select_icon.svg')
                    : const SizedBox();
              }),
            ],
          )),
    );
  }
}
