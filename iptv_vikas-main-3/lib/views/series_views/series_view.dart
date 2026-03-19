import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../components/linear_progress_custom_widget.dart';
import '../../core/analytics_service.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/search_view_model.dart';
import 'widgets/series_list_view_widget.dart';
import 'widgets/series_search_list_view_widget.dart';

class SeriesView extends StatefulWidget {
  const SeriesView({super.key});

  @override
  State<SeriesView> createState() => _SeriesViewState();
}

class _SeriesViewState extends State<SeriesView> {
  SearchViewModel searchViewModel = Get.find();

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'dashboard_series_screen');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService().logScreenView(
        screenName: 'Series_View',
        screenClass: 'SeriesView',
      );

      if (!loginViewModel.gettingSeriesData.value &&
          !loginViewModel.gotSeriesData.value) {
        loginViewModel.getSeriesDetailData(
          url: loginViewModel.userProfileInformation.value!.url,
          userName: loginViewModel.userProfileInformation.value!.userName,
          password: loginViewModel.userProfileInformation.value!.password,
          type: 'firstTime',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Column(
        children: [
          loginViewModel.gotSeriesData.value
              ? const Offstage()
              : const SizedBox(
                  height: 10.0,
                ),
          loginViewModel.gotSeriesData.value
              ? const Offstage()
              : LinearProgressCustomWidget(
                  currentProgress:
                      loginViewModel.seriesLinearProgressValue.value,
                ),
          Expanded(
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                child: searchViewModel.searchDataType.value == ""
                    ? const SeriesListViewWidget()
                    : const SeriesSearchListViewWidget()),
          ),
        ],
      );
    });
  }
}
