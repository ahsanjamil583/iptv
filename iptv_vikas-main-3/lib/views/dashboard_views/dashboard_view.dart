import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/dashboard_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/settings_view_model.dart';
import 'package:quick_iptv_player/views/dashboard_views/widgets/bottom_tab_bar_widget.dart';

import '../../components/all_search_text_field_custom_widget.dart';
import '../../components/banner_ad_widget.dart';
import '../../core/analytics_service.dart';
import '../../src/colors/colors.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/premium_view_model.dart';
import '../../view_models/user_account_detail_model.dart';
import '../home_views/home_view.dart';
import '../live_tv_views/live_tv_view.dart';
import '../movies_views/movies_view.dart';
import '../series_views/series_view.dart';
import 'widgets/app_bar_widget.dart';
import 'widgets/drawer_widget.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  DashboardViewModel dashboardViewModel = Get.find();

  UserAccountDetailViewModel userAccountDetailViewModel = Get.find();

  SettingsViewModel settingsViewModel = Get.find();

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();
  PremiumViewModel premiumViewModel = Get.find();

  var argument = Get.arguments;

  late final List<Widget> _pages;
  final Set<int> _visitedTabs = <int>{};
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();

    _pages = <Widget>[
      const HomeView(),
      const MoviesView(),
      const SeriesView(),
      const LiveTvView(),
    ];

    firebaseEventViewModel.firebaseCustomEvent(screenName: 'dashboard_screen');

    // Pre-mark all tabs as visited so IndexedStack builds them all upfront.
    // With sliver-based lists, this is cheap since only visible items render.
    _visitedTabs.addAll({0, 1, 2, 3});

    dashboardViewModel.scaffoldKey = GlobalKey<ScaffoldState>();
    _listen(dashboardViewModel.selectedTabIndex);
    _listen(premiumViewModel.removeAds);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      final initialTabIndex =
          loginViewModel.userProfileInformation.value!.loginType == "api"
              ? 0
              : 3;
      if (dashboardViewModel.selectedTabIndex.value != initialTabIndex) {
        dashboardViewModel.selectedTabIndex.value = initialTabIndex;
      }

      userAccountDetailViewModel.getUserAccountDetail();
      settingsViewModel.getSettingsData();

      if (argument != "SplashScreen") {
        if (loginViewModel.userProfileInformation.value!.loginType == "api") {
          loginViewModel.getMoviesDetailData(
              url: loginViewModel.userProfileInformation.value!.url,
              userName: loginViewModel.userProfileInformation.value!.userName,
              password: loginViewModel.userProfileInformation.value!.password,
              type: 'firstTime');
          _prefetchRemainingTabsForApiProfile();
        } else {
          loginViewModel.getAllFilesFromStorageIsolates(
              response:
                  loginViewModel.userProfileInformation.value!.m3uResponse,
              type: "firstTime");
        }
      } else {
        loginViewModel.movieDetailDataUpdated.value = true;
        loginViewModel.seriesDetailDataUpdated.value = true;
        loginViewModel.liveTvDetailDataUpdated.value = true;
        loginViewModel.epgDetailDataUpdated.value = true;
        loginViewModel.gotSeriesData.value = true;
        loginViewModel.gotLiveTvData.value = true;
        loginViewModel.gotMoviesData.value = true;
      }

      AnalyticsService().logScreenView(
        screenName: 'DashboardView',
        screenClass: 'DashboardView',
      );
    });
  }

  void _listen(dynamic rx) {
    _subscriptions.add(rx.listen((_) {
      if (mounted) {
        setState(() {});
      }
    }));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  Widget _buildIndexedTabView(int index) {
    final children = List<Widget>.generate(_pages.length, (tabIndex) {
      if (_visitedTabs.contains(tabIndex)) {
        return _pages[tabIndex];
      }
      return const SizedBox.shrink();
    });

    return IndexedStack(
      index: index,
      children: children,
    );
  }

  void _prefetchRemainingTabsForApiProfile() {
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) {
        return;
      }

      if (!loginViewModel.gettingSeriesData.value &&
          !loginViewModel.gotSeriesData.value) {
        loginViewModel.getSeriesDetailData(
          url: loginViewModel.userProfileInformation.value!.url,
          userName: loginViewModel.userProfileInformation.value!.userName,
          password: loginViewModel.userProfileInformation.value!.password,
          type: 'notFirstTime',
        );
      }

      if (!loginViewModel.gettingLiveTvData.value &&
          !loginViewModel.gotLiveTvData.value) {
        loginViewModel.getLiveTvDetailData(
          url: loginViewModel.userProfileInformation.value!.url,
          userName: loginViewModel.userProfileInformation.value!.userName,
          password: loginViewModel.userProfileInformation.value!.password,
          type: 'notFirstTime',
        );
      }

      if (!loginViewModel.epgDetailDataUpdated.value) {
        loginViewModel.getEpgDetailData(
          url: loginViewModel.userProfileInformation.value!.url,
          userName: loginViewModel.userProfileInformation.value!.userName,
          password: loginViewModel.userProfileInformation.value!.password,
          type: 'notFirstTime',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: dashboardViewModel.scaffoldKey,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.backgroundColor,
      drawer: const DrawerWidget(),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            final currentTab = dashboardViewModel.selectedTabIndex.value;
            final removeAds = premiumViewModel.removeAds.value;
            final size = MediaQuery.sizeOf(context);
            final isLandscape = orientation == Orientation.landscape ||
                size.width > size.height;

            return SizedBox.expand(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Offstage(
                    offstage: isLandscape && currentTab == 3,
                    child: AppBarWidget(
                      currentTab: currentTab,
                      removeAds: removeAds,
                    ),
                  ),
                  Offstage(
                    offstage: currentTab == 0 || currentTab == 3,
                    child: AllSearchTextFieldCustomWidget(
                      searchDataType: currentTab == 1 ? 'movies' : 'series',
                    ),
                  ),
                  Expanded(
                    child: Builder(builder: (context) {
                      _visitedTabs.add(currentTab);
                      return _buildIndexedTabView(currentTab);
                    }),
                  ),
                  Offstage(
                    offstage: isLandscape && currentTab == 3,
                    child: const BannerAdWidget(),
                  ),
                  Offstage(
                    offstage: isLandscape && currentTab == 3,
                    child: BottomTabBarWidget(currentIndex: currentTab),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
