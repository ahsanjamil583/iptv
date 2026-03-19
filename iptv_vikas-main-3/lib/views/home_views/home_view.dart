import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/views/home_views/widgets/continue_watching_widget.dart';
import 'package:quick_iptv_player/views/home_views/widgets/latest_famous_movies_widget.dart';

import '../../components/linear_progress_custom_widget.dart';
import '../../core/analytics_service.dart';
import '../../in_app_review_helper.dart';
import '../../view_models/firebase_event_view_model.dart';
import 'widgets/carouse_slider_widget.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'dashboard_home_screen');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService().logScreenView(
        screenName: 'HomeView',
        screenClass: 'HomeView',
      );
      InAppReviewHelper.handleAppLaunch();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return loginViewModel.gettingMoviesData.value &&
              !loginViewModel.movieDetailDataUpdated.value &&
              loginViewModel.moviesDetailAllData.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryColor,
              ),
            )
          : Column(
              children: [
                loginViewModel.gotMoviesData.value
                    ? const Offstage()
                    : const SizedBox(
                        height: 10.0,
                      ),
                loginViewModel.gotMoviesData.value
                    ? const Offstage()
                    : LinearProgressCustomWidget(
                        currentProgress:
                            loginViewModel.movieLinearProgressValue.value,
                      ),
                loginViewModel.movieDetailDataUpdated.value
                    ? const Offstage()
                    : const SizedBox(
                        height: 10.0,
                      ),
                Expanded(
                  child: CustomRefreshIndicator(
                      onRefresh: () =>
                          Future.delayed(const Duration(seconds: 2), () {
                            loginViewModel.getMoviesDetailData(
                                url: loginViewModel
                                    .userProfileInformation.value!.url,
                                userName: loginViewModel
                                    .userProfileInformation.value!.userName,
                                password: loginViewModel
                                    .userProfileInformation.value!.password,
                                type: "notFirstTime");
                          }),
                      builder: (BuildContext context, Widget child,
                          IndicatorController controller) {
                        return Stack(
                          alignment: Alignment.topCenter,
                          children: <Widget>[
                            if (!controller.isIdle && !controller.isLoading)
                              Positioned(
                                top: 30.0 * controller.value,
                                child: Row(
                                  children: [
                                    Transform.rotate(
                                        angle: controller.value * 2.1,
                                        child: const Icon(
                                          Icons.arrow_downward,
                                          color: AppColors.whiteColor,
                                        )),
                                    const SizedBox(
                                      width: 6.0,
                                    ),
                                    Text(
                                      controller.value < 1.0
                                          ? "Pull to refresh"
                                          : "Release to refresh",
                                      style: const TextStyle(
                                          color: AppColors.whiteColor),
                                    )
                                  ],
                                ),
                              ),
                            if (controller.isLoading)
                              Positioned(
                                top: 35.0 * controller.value,
                                child: const SizedBox(
                                  height: 30,
                                  width: 30,
                                  child: CircularProgressIndicator(
                                    color: AppColors.primaryColor,
                                  ),
                                ),
                              ),
                            Transform.translate(
                              offset: Offset(0, 90.0 * controller.value),
                              child: child,
                            ),
                          ],
                        );
                      },
                      child: CustomScrollView(
                        slivers: <Widget>[
                          if (loginViewModel.moviesDetailAllData.isEmpty)
                            SliverFillRemaining(
                              child: Center(child: noDataFoundWidget()),
                            )
                          else
                            SliverToBoxAdapter(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CarouseSliderWidget(),
                                  ContinueWatchingWidget(),
                                  SizedBox(height: 16.0),
                                  LatestFamousMoviesWidget(),
                                  SizedBox(height: 16.0),
                                ],
                              ),
                            ),
                        ],
                      )),
                ),
                /* Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CarouseSliderWidget(),
                SizedBox(height: 16.0,),
                // ContinueWatchingWidget(),
                //SizedBox(height: 30.0,),
                LatestFamousMoviesWidget(),
                SizedBox(height: 16.0,),
              ],
            ),
          ),*/
              ],
            );
    });
  }

  Widget noDataFoundWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset("assets/icons/empty_icon.svg"),
        const SizedBox(
          height: 10.0,
        ),
        const Text(
          "No Data Found",
          style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSansSemiBold'),
        ),
      ],
    );
  }
}
