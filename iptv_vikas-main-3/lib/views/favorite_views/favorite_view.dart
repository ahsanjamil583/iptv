import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/small_button_custom_widget.dart';
import '../../src/colors/colors.dart';
import '../../src/strings/strings.dart';
import '../../view_models/favorite_view_model.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/login_view_model.dart';
import 'widgets/favorite_live_tv_list_view_widget.dart';
import 'widgets/favorite_movies_list_view_widget.dart';
import 'widgets/favorite_series_list_view_widget.dart';

class FavoriteView extends StatefulWidget {
  const FavoriteView({super.key});

  @override
  State<FavoriteView> createState() => _FavoriteViewState();
}

class _FavoriteViewState extends State<FavoriteView> {

  FavoriteViewModel favoriteViewModel = Get.find();
  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  final List<Widget> _widgets = [
    const FavoriteLiveTvListViewWidget(),
    const FavoriteMoviesListViewWidget(),
    const FavoriteSeriesListViewWidget(),
  ];

  Future<void> _refreshFavorites() async {
    switch (favoriteViewModel.selectedTabIndex.value) {
      case 0:
        if (loginViewModel.userProfileInformation.value?.loginType == "api") {
          await loginViewModel.getLiveTvDetailData(
            url: loginViewModel.userProfileInformation.value!.url,
            userName: loginViewModel.userProfileInformation.value!.userName,
            password: loginViewModel.userProfileInformation.value!.password,
            type: 'firstTime',
          );
          await loginViewModel.getEpgDetailData(
            url: loginViewModel.userProfileInformation.value!.url,
            userName: loginViewModel.userProfileInformation.value!.userName,
            password: loginViewModel.userProfileInformation.value!.password,
            type: 'firstTime',
          );
        } else {
          loginViewModel.getAllFilesFromStorageIsolates(
            response: loginViewModel.userProfileInformation.value!.m3uResponse,
            type: "firstTime",
          );
        }
        break;
      case 1:
        await loginViewModel.getMoviesDetailData(
          url: loginViewModel.userProfileInformation.value!.url,
          userName: loginViewModel.userProfileInformation.value!.userName,
          password: loginViewModel.userProfileInformation.value!.password,
          type: 'notFirstTime',
        );
        break;
      case 2:
        await loginViewModel.getSeriesDetailData(
          url: loginViewModel.userProfileInformation.value!.url,
          userName: loginViewModel.userProfileInformation.value!.userName,
          password: loginViewModel.userProfileInformation.value!.password,
          type: 'firstTime',
        );
        break;
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'favorite_screen');
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    favoriteViewModel.selectedTabIndex.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return Scaffold(
        backgroundColor: AppColors.backgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              appBarWidget(),
              topTabBarWidget(),
              const SizedBox(height: 30.0,),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshFavorites,
                  child: _widgets[favoriteViewModel.selectedTabIndex.value],
                ),
              )
            ],
          ),
        ),
      );
    });
  }

  Widget appBarWidget(){
    return  Padding(
      padding: const EdgeInsets.fromLTRB(8.0, 16.0, 8.0, 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SmallButtonCustomWidget(
            icon: 'back_icon',
            height: 40.0,
            width: 40.0,
            iconColor: AppColors.whiteColor,
            onTap: () {
              Get.back();
            },
          ),
          const SizedBox(width: 10.0),
           Expanded(child: Text(AppStrings.favorites(context),
            maxLines: 1,
            textAlign: TextAlign.start,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 22,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
          )),
        ],
      ),
    );
  }

  Widget topTabBarWidget(){
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        tabWidget(
          index: 0,
          title: AppStrings.liveTv(context),
          onTap: (){
            favoriteViewModel.selectedTabIndex.value = 0;
          }
        ),
        tabWidget(
          index: 1,
          title: AppStrings.movies(context),
          onTap: (){
            favoriteViewModel.selectedTabIndex.value = 1;
          }
        ),
        tabWidget(
          index: 2,
          title: AppStrings.series(context),
          onTap: (){
            favoriteViewModel.selectedTabIndex.value = 2;
          }
        )
      ],
    );
  }

  Widget tabWidget({title,onTap,index}){
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6.0,horizontal: 20.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.0),
          color: favoriteViewModel.selectedTabIndex.value == index?AppColors.primaryColor:null,
        ),
        child: Center(
          child: Text(
            title,style: const TextStyle(fontSize: 14,color: AppColors.whiteColor,fontFamily: 'youtubeSansBold'),
          ),
        ),
      ),
    );
  }
}
