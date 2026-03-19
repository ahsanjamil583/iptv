import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';

import '../../components/linear_progress_custom_widget.dart';
import '../../core/analytics_service.dart';
import '../../view_models/firebase_event_view_model.dart';
import 'widgets/movies_list_view_widget.dart';
import 'widgets/movies_search_list_view_widget.dart';

class MoviesView extends StatefulWidget {
  const MoviesView({super.key});

  @override
  State<MoviesView> createState() => _MoviesViewState();
}

class _MoviesViewState extends State<MoviesView> {
  SearchViewModel searchViewModel = Get.find();

  LoginViewModel loginViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'dashboard_movie_screen');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService().logScreenView(
        screenName: 'Movies_View',
        screenClass: 'MoviesView',
      );

      if (!loginViewModel.gettingMoviesData.value &&
          !loginViewModel.gotMoviesData.value) {
        loginViewModel.getMoviesDetailData(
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
    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          Expanded(
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                child: searchViewModel.searchDataType.value == ""
                    ? const MoviesListViewWidget()
                    : const MoviesSearchListViewWidget()),
          ),
        ],
      );
    });
  }
}
