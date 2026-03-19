import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';

import '../../components/linear_progress_custom_widget.dart';
import '../../core/analytics_service.dart';
import '../../view_models/firebase_event_view_model.dart';
import 'widgets/epg_dashboard_widget.dart';
import 'widgets/live_tv_list_view_widget.dart';
import 'widgets/m3u_live_channels_dashboard_widget.dart';

class LiveTvView extends StatefulWidget {
  const LiveTvView({super.key});

  @override
  State<LiveTvView> createState() => _LiveTvViewState();
}

class _LiveTvViewState extends State<LiveTvView> {
  final SearchViewModel searchViewModel = Get.find();
  final LoginViewModel loginViewModel = Get.find();
  final FirebaseEventViewModel firebaseEventViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  late final Widget _apiDashboardView;
  late final Widget _m3uDashboardView;
  late final Widget _fallbackListView;

  Future<void> _refreshLiveTv() async {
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
      return;
    }

    loginViewModel.getAllFilesFromStorageIsolates(
      response: loginViewModel.userProfileInformation.value!.m3uResponse,
      type: "firstTime",
    );
  }

  @override
  void initState() {
    super.initState();
    _apiDashboardView = const EpgDashboardWidget(
      key: PageStorageKey<String>('epg_dashboard_widget'),
    );
    _m3uDashboardView = const M3uLiveChannelsDashboardWidget(
      key: PageStorageKey<String>('m3u_live_dashboard_widget'),
    );
    _fallbackListView = const LiveTvListViewWidget(
      key: PageStorageKey<String>('live_tv_list_widget'),
    );

    firebaseEventViewModel.firebaseCustomEvent(
      screenName: 'dashboard_live_tv_screen',
    );

    _listen(loginViewModel.gotLiveTvData);
    _listen(loginViewModel.gettingLiveTvData);
    _listen(loginViewModel.liveTvLinearProgressValue);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService().logScreenView(
        screenName: 'LiveTv_View',
        screenClass: 'LiveTvView',
      );

      if (!loginViewModel.gettingLiveTvData.value &&
          !loginViewModel.gotLiveTvData.value) {
        if (loginViewModel.userProfileInformation.value!.loginType == "api") {
          loginViewModel.getLiveTvDetailData(
            url: loginViewModel.userProfileInformation.value!.url,
            userName: loginViewModel.userProfileInformation.value!.userName,
            password: loginViewModel.userProfileInformation.value!.password,
            type: 'firstTime',
          );
          loginViewModel.getEpgDetailData(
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
      }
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

  @override
  Widget build(BuildContext context) {
    if (!loginViewModel.gotLiveTvData.value) {
      return Column(
        children: [
          const SizedBox(height: 10.0),
          LinearProgressCustomWidget(
            currentProgress: loginViewModel.liveTvLinearProgressValue.value,
          ),
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF1E9CA4),
              ),
            ),
          ),
        ],
      );
    }

    final loginType =
        loginViewModel.userProfileInformation.value?.loginType?.toLowerCase() ??
            '';

    if (loginType == 'api') {
      return _apiDashboardView;
    }

    if (loginType.isNotEmpty) {
      return _m3uDashboardView;
    }

    return _fallbackListView;
  }
}
