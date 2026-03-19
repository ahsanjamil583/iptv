import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/models/custom_models/detail_data_models/movies_series_detail_data_model.dart';
import 'package:quick_iptv_player/view_models/connectivity_view_model.dart';
import 'package:quick_iptv_player/view_models/user_account_detail_model.dart';
import 'package:quick_iptv_player/view_models/settings_view_model.dart';

import '../components/custom_dialogs/did_not_get_all_data_dialog.dart';
import '../models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import '../models/custom_models/user_profile_data_models/user_profile_data_model.dart';
import '../models/general_models/account_detail_model.dart';
import '../routes/app_pages.dart';
import '../services/get_all_data_service.dart';
import '../src/colors/colors.dart';
import '../src/strings/strings.dart';

UserAccountDetailViewModel userAccountDetailViewModel = Get.find();

ConnectivityViewModel connectivityViewModel = Get.find();


GetAllDataService getAllDataService = GetAllDataService();

enum XtreamAccountIssueType {
  none,
  invalidCredentials,
  accountInUse,
  expired,
  disabled,
  network,
  unknown,
}

class XtreamAccountState {
  const XtreamAccountState({
    required this.type,
    required this.title,
    required this.message,
    this.canForceLogin = false,
  });

  final XtreamAccountIssueType type;
  final String title;
  final String message;
  final bool canForceLogin;

  bool get hasIssue => type != XtreamAccountIssueType.none;
}

class LoginViewModel extends GetxController {
  final userProfileInformation = Rxn<UserProfileDataModel>();
  final currentXtreamAccountDetail = Rxn<AccountDetailModel>();
  final lastXtreamStatusMessage = ''.obs;

  final loginFormKey = GlobalKey<FormState>();

  TextEditingController? fullNameTextEditingController =
      TextEditingController();
  TextEditingController? usernameTextEditingController =
      TextEditingController();
  TextEditingController? passwordTextEditingController =
      TextEditingController();
  TextEditingController? hostUrlTextEditingController = TextEditingController();
  TextEditingController? m3uUrlTextEditingController = TextEditingController();
  TextEditingController? epgUrlTextEditingController = TextEditingController();

  var loginFormFocusNodes =
      [FocusNode(), FocusNode(), FocusNode(), FocusNode(), FocusNode()].obs;

  RxBool movieDetailDataUpdated = false.obs;

  RxBool seriesDetailDataUpdated = false.obs;

  RxBool liveTvDetailDataUpdated = false.obs;

  RxBool epgDetailDataUpdated = false.obs;

  var moviesDetailAllData = <String, List<MoviesSeriesDetailDataModel>>{}.obs;

  Map<String, List<MoviesSeriesDetailDataModel>> oldMoviesDetailAllData = {};

  Map<String, List<MoviesSeriesDetailDataModel>> moviesDetailAllDataCopyMap =
      {};

  var latestMoviesData = <MoviesSeriesDetailDataModel>[].obs;

  final seriesDetailAllData = <String, List<MoviesSeriesDetailDataModel>>{}.obs;

  Map<String, List<MoviesSeriesDetailDataModel>> seriesDetailAllDataCopyMap =
      {};

  Map<String, List<MoviesSeriesDetailDataModel>> oldSeriesDetailAllData = {};

  var latestSeriesData = <MoviesSeriesDetailDataModel>[].obs;

  final liveTvDetailAllData = <String, List<LiveTvDetailDataModel>>{}.obs;

  Map<String, List<LiveTvDetailDataModel>> oldLiveTvDetailAllData = {};

  Map<String, List<LiveTvDetailDataModel>> liveTvDetailAllDataCopyMap = {};

  var liveTvEpgData = <Map<String, dynamic>>[].obs;

  var epgData = <dynamic, dynamic>{}.obs;

  RxInt movieHaveData = 0.obs;

  RxInt seriesHaveData = 0.obs;

  RxInt selectedSeasonIndex = 0.obs;

  var seasonList = <int, dynamic>{}.obs;

  RxInt movieLinearProgressValue = 0.obs;

  RxInt seriesLinearProgressValue = 0.obs;

  RxInt liveTvLinearProgressValue = 0.obs;

  RxBool gettingMoviesData = false.obs;

  RxBool gotMoviesData = false.obs;

  RxBool gettingLiveTvData = false.obs;

  RxBool gotLiveTvData = false.obs;

  RxBool gettingSeriesData = false.obs;

  RxBool gotSeriesData = false.obs;

  RxBool loginStatus = false.obs;

  RxString m3uPlaylistContent = "".obs;

  RxString epgSearchValue = "".obs;

  TextEditingController searchTextEditingController = TextEditingController();

  int _toInt(dynamic value) {
    if (value == null) {
      return 0;
    }
    return int.tryParse(value.toString()) ?? 0;
  }

  void _logXtream(String message, {Map<String, dynamic>? details}) {
    final suffix = details == null ? '' : ' | $details';
    debugPrint('[XtreamAuth] $message$suffix');
  }

  String _normalizeHostUrl(String url) {
    return url.trim().replaceAll(RegExp(r'/$'), '');
  }

  XtreamAccountState _resolveXtreamAccountState(AccountDetailModel accountDetail) {
    final userInfo = accountDetail.userInfo;
    if (userInfo == null) {
      return const XtreamAccountState(
        type: XtreamAccountIssueType.unknown,
        title: 'Login failed',
        message: 'The server returned an incomplete account response.',
      );
    }

    final auth = userInfo.auth.toString() == '1';
    final status = userInfo.status?.toString() ?? '';
    final activeConnections = _toInt(userInfo.activeCons);
    final maxConnections = _toInt(userInfo.maxConnections);
    final rawMessage = userInfo.message?.toString().trim() ?? '';
    final loweredMessage = rawMessage.toLowerCase();

    if (auth && (status.isEmpty || status.toLowerCase() == 'active')) {
      return XtreamAccountState(
        type: XtreamAccountIssueType.none,
        title: 'Connected',
        message: rawMessage.isNotEmpty
            ? rawMessage
            : 'Account active. Active connections: $activeConnections/$maxConnections',
      );
    }

    if (status.toLowerCase() == 'expired') {
      return const XtreamAccountState(
        type: XtreamAccountIssueType.expired,
        title: 'Account expired',
        message: 'This Xtream account has expired. Renew it with your IPTV provider and try again.',
      );
    }

    if (status.isNotEmpty &&
        status.toLowerCase() != 'active' &&
        status.toLowerCase() != 'expired') {
      return XtreamAccountState(
        type: XtreamAccountIssueType.disabled,
        title: 'Account unavailable',
        message: rawMessage.isNotEmpty
            ? rawMessage
            : 'This Xtream account is currently $status. Contact your IPTV provider.',
      );
    }

    final connectionLimitReached =
        maxConnections > 0 && activeConnections >= maxConnections;
    final looksLikeConcurrencyIssue = loweredMessage.contains('already') ||
        loweredMessage.contains('active') ||
        loweredMessage.contains('connection') ||
        loweredMessage.contains('limit') ||
        connectionLimitReached;

    if (!auth && looksLikeConcurrencyIssue) {
      return XtreamAccountState(
        type: XtreamAccountIssueType.accountInUse,
        title: 'Account already in use',
        message: rawMessage.isNotEmpty
            ? '$rawMessage\n\nActive connections: $activeConnections/$maxConnections'
            : 'This account has reached its active connection limit ($activeConnections/$maxConnections). '
                'Stop playback on the other device, wait a few seconds, then retry.',
        canForceLogin: true,
      );
    }

    if (!auth) {
      return XtreamAccountState(
        type: XtreamAccountIssueType.invalidCredentials,
        title: 'Login failed',
        message: rawMessage.isNotEmpty
            ? rawMessage
            : 'Username, password, or host URL is incorrect.',
      );
    }

    return XtreamAccountState(
      type: XtreamAccountIssueType.unknown,
      title: 'Login failed',
      message: rawMessage.isNotEmpty
          ? rawMessage
          : 'The server rejected this account for an unknown reason.',
    );
  }

  void _clearLoadedProfileData() {
    liveTvDetailAllData.clear();
    moviesDetailAllData.clear();
    seriesDetailAllData.clear();
    latestMoviesData.clear();
    latestSeriesData.clear();
    oldLiveTvDetailAllData.clear();
    oldMoviesDetailAllData.clear();
    oldSeriesDetailAllData.clear();
    liveTvDetailAllDataCopyMap.clear();
    moviesDetailAllDataCopyMap.clear();
    seriesDetailAllDataCopyMap.clear();
    epgData.clear();
    liveTvEpgData.clear();

    gotLiveTvData.value = false;
    gotMoviesData.value = false;
    gotSeriesData.value = false;
    movieDetailDataUpdated.value = false;
    seriesDetailDataUpdated.value = false;
    liveTvDetailDataUpdated.value = false;
    epgDetailDataUpdated.value = false;
  }

  Future<void> _setAllProfilesLoggedOut() async {
    final profilesBox = Hive.box<UserProfileDataModel>('profiles');
    for (var i = 0; i < profilesBox.length; i++) {
      final element = profilesBox.getAt(i);
      if (element == null) {
        continue;
      }
      final profileData = UserProfileDataModel(
        name: element.name,
        userName: element.userName,
        password: element.password,
        url: element.url,
        loginType: element.loginType,
        date: element.date,
        latestMovieData: element.latestMovieData,
        latestSeriesData: element.latestSeriesData,
        liveTvDetailData: element.liveTvDetailData,
        movieDetailData: element.movieDetailData,
        seriesDetailData: element.seriesDetailData,
        fullUrl: element.fullUrl,
        loginStatus: false,
        epgData: element.epgData,
        m3uResponse: element.m3uResponse,
      );
      await profilesBox.putAt(i, profileData);
    }
    await profilesBox.compact();
  }

  Future<void> _persistLoggedInProfile(UserProfileDataModel userProfileData) async {
    final profilesBox = Hive.box<UserProfileDataModel>('profiles');
    await _setAllProfilesLoggedOut();

    if (profilesBox.containsKey(userProfileData.name)) {
      await profilesBox.put(userProfileData.name, userProfileData);
    } else {
      await profilesBox.put(userProfileData.name, userProfileData);
    }
    await profilesBox.compact();

    _clearLoadedProfileData();
    userProfileInformation.value = userProfileData;
  }

  Future<void> _showXtreamAccountIssueDialog({
    required String name,
    required String userName,
    required String password,
    required String hostUrl,
    required String loginType,
    required String fullUrl,
    required XtreamAccountState state,
  }) async {
    Get.defaultDialog(
      title: state.title,
      middleText: state.message,
      textCancel: 'Close',
      textConfirm: state.canForceLogin ? 'Force Login' : 'Retry',
      confirmTextColor: Colors.white,
      buttonColor: AppColors.primaryColor,
      cancelTextColor: AppColors.greyColor,
      onConfirm: () {
        Get.back();
        if (state.canForceLogin) {
          loginStatusApiCalling(
            name: name,
            userName: userName,
            password: password,
            hostUrl: hostUrl,
            loginType: loginType,
            fullUrl: fullUrl,
            forceLogin: true,
          );
        }
      },
    );
  }

  bool _isXtreamAuthSuccess(dynamic data) {
    if (data is! Map) {
      return true;
    }

    final userInfo = data['user_info'];
    if (userInfo is Map && userInfo.containsKey('auth')) {
      return userInfo['auth'].toString() == '1';
    }

    return true;
  }

  void _handleInvalidApiCredentials() {
    gettingMoviesData.value = false;
    gettingSeriesData.value = false;
    gettingLiveTvData.value = false;
    gotMoviesData.value = false;
    gotSeriesData.value = false;
    gotLiveTvData.value = false;
    movieDetailDataUpdated.value = false;
    seriesDetailDataUpdated.value = false;
    liveTvDetailDataUpdated.value = false;
    epgDetailDataUpdated.value = false;
    showToast(title: "Wrong Credentials", type: "Error");
  }

  logoutAllProfiles() async {
    await _setAllProfilesLoggedOut();
  }

  Future<AccountDetailModel?> fetchXtreamAccountDetails({
    required String hostUrl,
    required String userName,
    required String password,
  }) async {
    final dio = Dio();
    final normalizedHostUrl = _normalizeHostUrl(hostUrl);

    try {
      final response = await dio.get(
        '$normalizedHostUrl/player_api.php?',
        queryParameters: {
          'username': userName,
          'password': password,
        },
      );

      if (response.statusCode != 200 || response.data is! Map) {
        _logXtream('Unexpected account response', details: {
          'statusCode': response.statusCode,
          'responseType': response.data.runtimeType.toString(),
        });
        return null;
      }

      final accountDetail =
          AccountDetailModel.fromJson(Map<String, dynamic>.from(response.data));
      currentXtreamAccountDetail.value = accountDetail;
      lastXtreamStatusMessage.value = accountDetail.userInfo?.message?.toString() ?? '';
      _logXtream('Fetched account status', details: {
        'auth': accountDetail.userInfo?.auth?.toString(),
        'status': accountDetail.userInfo?.status?.toString(),
        'activeCons': accountDetail.userInfo?.activeCons?.toString(),
        'maxConnections': accountDetail.userInfo?.maxConnections?.toString(),
        'message': accountDetail.userInfo?.message?.toString(),
      });
      return accountDetail;
    } on DioException catch (e) {
      _logXtream('Account status request failed', details: {
        'error': e.toString(),
        'statusCode': e.response?.statusCode,
      });
      return null;
    }
  }

  Future<AccountDetailModel?> refreshCurrentXtreamStatus() async {
    final profile = userProfileInformation.value;
    if (profile == null || profile.loginType != 'api') {
      return null;
    }

    final detail = await fetchXtreamAccountDetails(
      hostUrl: profile.url,
      userName: profile.userName,
      password: profile.password,
    );
    if (detail != null) {
      userAccountDetailViewModel.addUserAccountDetail(
        name: profile.name,
        accountDetailModel: detail,
        hostUrl: profile.url,
      );
    }
    return detail;
  }

  String currentXtreamConnectionSummary() {
    final userInfo = currentXtreamAccountDetail.value?.userInfo;
    if (userInfo == null) {
      return 'Connection data unavailable';
    }
    return '${_toInt(userInfo.activeCons)}/${_toInt(userInfo.maxConnections)} active';
  }

  Future<void> logoutCurrentProfile({bool notifyServer = true}) async {
    final profile = userProfileInformation.value;
    if (profile == null) {
      return;
    }

    if (notifyServer && profile.loginType == 'api') {
      await refreshCurrentXtreamStatus();
      _logXtream(
        'Logout requested. Xtream APIs do not expose a standard session-release endpoint, so logout is local only.',
        details: {'profile': profile.name},
      );
    }

    await _setAllProfilesLoggedOut();
    _clearLoadedProfileData();
    currentXtreamAccountDetail.value = null;
    lastXtreamStatusMessage.value = '';
    userProfileInformation.value = null;
  }

  Future<void> loginWithM3uUrl({fullUrl, name, newProfile, type}) async {
    Get.defaultDialog(
      backgroundColor: Colors.transparent,
      barrierDismissible: false,
      onWillPop: () async => false,
      content: Container(
        padding: EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 0.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryColor),
          ],
        ),
      ),
    );

    final dio = Dio();

    try {
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory(); // iOS-specific
      }

      var response = await dio.downloadUri(
        Uri.parse(fullUrl),
        '${directory!.path}/${name}.m3u',
        options: Options(
            responseType: ResponseType.bytes,
            followRedirects: false,
            validateStatus: (status) {
              return status! < 500;
            }),
        onReceiveProgress: (received, total) {},
      );
      if (response.statusCode == 200) {
        Get.back();
        final file = await File('${directory.path}/${name}.m3u');
        final contents = await file.readAsString();
        m3uPlaylistContent.value = contents;
        await file.delete();

        var profilesBox = Hive.box<UserProfileDataModel>('profiles');

        if (newProfile) {
          final userProfileData = UserProfileDataModel(
              name: fullNameTextEditingController!.text,
              userName: '',
              password: '',
              url: '',
              date: DateTime.now(),
              loginStatus: false,
              loginType: 'url',
              // videoUrl: videoHostUrl,
              fullUrl: fullUrl,
              liveTvDetailData: {},
              movieDetailData: {},
              seriesDetailData: {},
              latestMovieData: [],
              latestSeriesData: [],
              epgData: {},
              m3uResponse: m3uPlaylistContent.value);

          await profilesBox
              .put(fullNameTextEditingController!.text, userProfileData)
              .then((value) {
            profilesBox.compact();

            // Clear all in-memory data from previous profile
            liveTvDetailAllData.clear();
            moviesDetailAllData.clear();
            seriesDetailAllData.clear();
            latestMoviesData.clear();
            latestSeriesData.clear();
            oldLiveTvDetailAllData.clear();
            oldMoviesDetailAllData.clear();
            oldSeriesDetailAllData.clear();
            liveTvDetailAllDataCopyMap.clear();
            moviesDetailAllDataCopyMap.clear();
            seriesDetailAllDataCopyMap.clear();
            epgData.clear();
            liveTvEpgData.clear();

            // Reset data flags so dashboard fetches fresh data
            gotLiveTvData.value = false;
            gotMoviesData.value = false;
            gotSeriesData.value = false;
            movieDetailDataUpdated.value = false;
            seriesDetailDataUpdated.value = false;
            liveTvDetailDataUpdated.value = false;
            epgDetailDataUpdated.value = false;

            userProfileInformation.value = userProfileData;

            Get.offAllNamed(Routes.dashboardView);
          });
        } else {
          final userProfileData = UserProfileDataModel(
              name: userProfileInformation.value!.name,
              userName: userProfileInformation.value!.userName,
              password: userProfileInformation.value!.password,
              url: userProfileInformation.value!.url,
              loginType: userProfileInformation.value!.loginType,
              fullUrl: fullUrl,
              date: DateTime.now(),
              loginStatus: false,
              liveTvDetailData: userProfileInformation.value!.liveTvDetailData,
              movieDetailData: userProfileInformation.value!.movieDetailData,
              seriesDetailData: userProfileInformation.value!.seriesDetailData,
              latestMovieData: userProfileInformation.value!.latestMovieData,
              latestSeriesData: userProfileInformation.value!.latestSeriesData,
              epgData: userProfileInformation.value!.epgData,
              m3uResponse: m3uPlaylistContent.value);

          var index = profilesBox.values.toList().indexWhere(
              (element) => element.name == userProfileInformation.value!.name);

          await profilesBox.putAt(index, userProfileData).then((value) {
            profilesBox.compact();
            userProfileInformation.value = userProfileData;
            if (type == "forceRefresh") {
              getAllFilesFromStorageIsolates(
                  response: userProfileInformation.value!.m3uResponse,
                  type: "forceRefresh");
            } else {
              Get.offAllNamed(Routes.dashboardView);
            }
          });
        }
      } else {
        showToast(title: "Invalid Url", type: "Error");
      }
    } on DioException catch (e) {
      Get.back();
      debugPrint("Error : $e");
      if (e.response == null) {
        if (connectivityViewModel.internetConnectivity.value) {
          Future.delayed(
            const Duration(seconds: 1),
            () {
              showToast(title: "Invalid Url", type: "Error");
            },
          );
        } else {
          Future.delayed(
            const Duration(seconds: 1),
            () {
              showToast(title: "No Internet Connection", type: "Error");
            },
          );
        }
      } else if (e.response!.statusCode.toString() == '404') {
        Future.delayed(
          const Duration(seconds: 1),
          () {
            showToast(title: "Invalid Url", type: "Error");
          },
        );
      } else if (e.response!.statusCode.toString() == '500') {
        Future.delayed(
          const Duration(seconds: 1),
          () {
            showToast(title: "Internal Server Error", type: "Error");
          },
        );
      } else {
        Future.delayed(
          const Duration(seconds: 1),
          () {
            showToast(title: "Invalid Url", type: "Error");
          },
        );
      }
    }
  }

  void getAllFilesFromStorageIsolates({response, required type}) async {
    liveTvLinearProgressValue.value = 0;

    gettingMoviesData.value = true;
    gettingSeriesData.value = true;
    gettingLiveTvData.value = true;

    movieDetailDataUpdated.value = false;
    seriesDetailDataUpdated.value = false;
    liveTvDetailDataUpdated.value = false;

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    final responseData =
        await compute(getAllDataService.getAllDataFromResponse, response);

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    moviesDetailAllData.value = responseData['moviesList'];
    seriesDetailAllData.value = responseData['seriesList'];
    liveTvDetailAllData.value = responseData['liveTvList'];

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    oldLiveTvDetailAllData = {};
    oldMoviesDetailAllData = {};
    oldSeriesDetailAllData = {};

    oldLiveTvDetailAllData = responseData['liveTvList'];
    oldMoviesDetailAllData = responseData['moviesList'];
    oldSeriesDetailAllData = responseData['seriesList'];
    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 2;

    gettingMoviesData.value = false;
    gettingSeriesData.value = false;
    gettingLiveTvData.value = false;

    movieDetailDataUpdated.value = true;
    seriesDetailDataUpdated.value = true;
    liveTvDetailDataUpdated.value = true;

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;
    print("ddawdwad ${type}");
    if (type == 'firstTime' || type == 'forceRefresh') {
      gotLiveTvData.value = true;
    }

    saveProfileData(type: type);
  }

  loginStatusApiCalling(
      {name,
      userName,
      password,
      hostUrl,
      loginType,
      fullUrl,
      bool forceLogin = false}) async {
    Get.defaultDialog(
      backgroundColor: Colors.transparent,
      barrierDismissible: false,
      onWillPop: () async => false,
      content: Container(
        padding: EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 0.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primaryColor),
          ],
        ),
      ),
    );

    try {
      final normalizedHostUrl = _normalizeHostUrl(hostUrl);
      final accountDetailModel = await fetchXtreamAccountDetails(
        hostUrl: normalizedHostUrl,
        userName: userName,
        password: password,
      );

      if (Get.isDialogOpen ?? false) {
        Get.back();
      }

      if (accountDetailModel == null) {
        showToast(title: "Could not reach Xtream server", type: "Error");
        return;
      }

      final accountState = _resolveXtreamAccountState(accountDetailModel);
      final canProceed = !accountState.hasIssue ||
          (forceLogin && accountState.canForceLogin);

      if (!canProceed) {
        _logXtream('Login blocked', details: {
          'issue': accountState.type.name,
          'message': accountState.message,
        });
        await _showXtreamAccountIssueDialog(
          name: name,
          userName: userName,
          password: password,
          hostUrl: normalizedHostUrl,
          loginType: loginType,
          fullUrl: fullUrl,
          state: accountState,
        );
        return;
      }

      if (forceLogin && accountState.hasIssue) {
        showToast(
          title: 'Force login enabled. Previous device was not disconnected automatically.',
          type: "Info",
        );
      }

      userAccountDetailViewModel.addUserAccountDetail(
        name: name,
        accountDetailModel: accountDetailModel,
        hostUrl: normalizedHostUrl,
      );

      final userProfileData = UserProfileDataModel(
        name: (name ?? fullNameTextEditingController!.text).toString(),
        userName: userName,
        password: password,
        url: normalizedHostUrl,
        date: DateTime.now(),
        loginStatus: true,
        loginType: loginType,
        fullUrl: fullUrl,
        liveTvDetailData: {},
        movieDetailData: {},
        seriesDetailData: {},
        latestMovieData: [],
        latestSeriesData: [],
        epgData: {},
        m3uResponse: "",
      );

      await _persistLoggedInProfile(userProfileData);
      Get.offAllNamed(Routes.dashboardView);
      if (accountState.type == XtreamAccountIssueType.accountInUse) {
        showToast(
          title: 'Logged in locally. If streams still fail, stop playback on the other device or contact your provider.',
          type: "Info",
        );
      }
    } on DioException catch (e) {
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
      if (e.response == null) {
        showToast(title: "Xtream server unreachable", type: "Error");
        // if(connectivityController.internetConnectivity.value){
        //   showSnackBar("${AppStrings.wrongCredentials.tr}", AppColors.redColor, context,'Error');
        // }
        // else{
        //   showSnackBar("${AppStrings.noInternetConnection.tr}", AppColors.redColor, context,'Error');
        // }
      } else if (e.response!.statusCode.toString() == '404') {
        showToast(title: "Wrong Credentials", type: "Error");
      } else if (e.response!.statusCode.toString() == '500') {
        showToast(title: "internal Server Error", type: "Error");
      } else {
        showToast(title: "Wrong Credentials", type: "Error");
      }
    }
  }

  forceRefreshAllData({url, userName, password}) {
    if (userProfileInformation.value!.loginType == "api") {
      gotMoviesData.value = false;
      gotSeriesData.value = false;
      gotLiveTvData.value = false;
      getMoviesDetailData(
          url: url,
          userName: userName,
          password: password,
          type: "forceRefresh");
      getSeriesDetailData(
          url: url,
          userName: userName,
          password: password,
          type: "forceRefresh");
      getLiveTvDetailData(
          url: url,
          userName: userName,
          password: password,
          type: "forceRefresh");
      getEpgDetailData(
          url: url,
          userName: userName,
          password: password,
          type: "forceRefresh");
    } else {
      gotLiveTvData.value = false;
      loginWithM3uUrl(
          name: userProfileInformation.value!.name,
          fullUrl: userProfileInformation.value!.fullUrl,
          newProfile: false,
          type: "forceRefresh");
    }
  }

  getMoviesDetailData({url, userName, password, required type}) async {
     print('\n🎬 ===== getMoviesDetailData CALLED =====');
  print('📍 URL: $url');
  print('👤 Username: $userName');
    gettingMoviesData.value = true;

    movieLinearProgressValue.value = 0;

    movieDetailDataUpdated.value = false;

    movieLinearProgressValue.value = movieLinearProgressValue.value + 1;

    List<dynamic> movieCategories = await getVideoCategoriesOrData(
        url: url,
        userName: userName,
        password: password,
        action: 'get_vod_categories',
        type: 'movies');

        // ✅ YAHAN DEBUG CODE ADD KARO
    print('\n🎬 ===== MOVIES CATEGORIES DEBUG =====');
    print('📊 Categories count: ${movieCategories.length}');
    if (movieCategories.isNotEmpty) {
      print('📄 First 3 categories:');
      for (int i = 0; i < (movieCategories.length > 3 ? 3 : movieCategories.length); i++) {
        print('   ${i+1}. ${movieCategories[i]}');
      }
    } else {
      print('❌ No categories found!');
    }
    print('🎬 ===== END CATEGORIES DEBUG =====\n');

    movieLinearProgressValue.value = movieLinearProgressValue.value + 1;

    List<dynamic> movieData = await getVideoCategoriesOrData(
        url: url,
        userName: userName,
        password: password,
        action: 'get_vod_streams',
        type: 'movies',
        
        );

         print('\n🎥 ===== MOVIES STREAMS DEBUG =====');
    print('📊 Streams count: ${movieData.length}');
    if (movieData.isNotEmpty) {
      print('📄 First 3 movies:');
      for (int i = 0; i < (movieData.length > 3 ? 3 : movieData.length); i++) {
        print('   ${i+1}. ID: ${movieData[i]['stream_id']}, Name: ${movieData[i]['name']}');
      }
      print('📊 Total movies available: ${movieData.length}');
    } else {
      print('❌ No movies found!');
      
      // Agar movies empty hain to error check karo
      print('⚠️ This could mean:');
      print('   - Server has no movies');
      print('   - API endpoint wrong');
      print('   - Authentication failed');
    }
    print('🎥 ===== END STREAMS DEBUG =====\n');

    movieLinearProgressValue.value = movieLinearProgressValue.value + 1;

    var movieArgument = {
    'movieCategories': movieCategories,
    'movieData': movieData,
    'userName': userName,     // 👈 IMPORTANT
    'password': password,      // 👈 IMPORTANT
    'baseURL': url            // 👈 IMPORTANT
  };
  print('📦 Sending to isolate with args: ${movieArgument.keys}');


    final returnedMovieLatestData = await compute(
        getAllDataService.getMoviesLatestDataIsolate, movieArgument);

    movieLinearProgressValue.value = movieLinearProgressValue.value + 1;

    latestMoviesData.value = returnedMovieLatestData['latestMovieData'];

    final returnedMovieData =
        await compute(getAllDataService.getMoviesDataIsolate, movieArgument);

    movieLinearProgressValue.value = movieLinearProgressValue.value + 1;

    moviesDetailAllData.value = returnedMovieData['movieDetailData'];

    moviesDetailAllDataCopyMap = {};

    moviesDetailAllData.forEach((key, value) {
      moviesDetailAllDataCopyMap[key] =
          List.from(value); // create a copy of the list
    });

    oldMoviesDetailAllData = {};

    oldMoviesDetailAllData = returnedMovieData['movieDetailData'];

    movieLinearProgressValue.value = movieLinearProgressValue.value + 1;

    movieDetailDataUpdated.value = true;

    gettingMoviesData.value = false;

    if (type == 'firstTime' || type == 'forceRefresh') {
      gotMoviesData.value = true;
    }

    saveProfileData(type: type);
  }

  getSeriesDetailData({url, userName, password, required type}) async {
    print("==============1");

    gettingSeriesData.value = true;

    seriesLinearProgressValue.value = 0;

    seriesDetailDataUpdated.value = false;

    seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;
    print("==============2");

    List<dynamic> seriesCategories = await getVideoCategoriesOrData(
        url: url,
        userName: userName,
        password: password,
        action: 'get_series_categories',
        type: 'series');
    print("==============3");

    seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;

    List<dynamic> seriesData = await getVideoCategoriesOrData(
        url: url,
        userName: userName,
        password: password,
        action: 'get_series',
        type: 'series');
    print("==============4");

    seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;
    print("==============5");

    var seriesArgument = {
      'seriesCategories': seriesCategories,
      'seriesData': seriesData
    };
    print("==============6");

    final returnedSeriesLatestData = await compute(
        getAllDataService.getSeriesLatestDataIsolate, seriesArgument);

    print("==============7");
    seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;

    latestSeriesData.value = returnedSeriesLatestData['latestSeriesData'];

    final returnedSeriesData =
        await compute(getAllDataService.getSeriesDataIsolate, seriesArgument);

    seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;

    seriesDetailAllData.value = returnedSeriesData['seriesDetailData'];

    seriesDetailAllDataCopyMap = {};

    seriesDetailAllData.forEach((key, value) {
      seriesDetailAllDataCopyMap[key] =
          List.from(value); // create a copy of the list
    });

    oldSeriesDetailAllData = {};

    oldSeriesDetailAllData = returnedSeriesData['seriesDetailData'];

    seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;

    seriesDetailDataUpdated.value = true;

    gettingSeriesData.value = false;
    print("==============");

    if (type == 'firstTime' || type == 'forceRefresh') {
      gotSeriesData.value = true;
    }

    saveProfileData(type: type);
  }

  getLiveTvDetailData({url, userName, password, required type}) async {
    gettingLiveTvData.value = true;

    liveTvLinearProgressValue.value = 0;

    liveTvDetailDataUpdated.value = false;

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    List<dynamic> liveTvCategories = await getVideoCategoriesOrData(
        url: url,
        userName: userName,
        password: password,
        action: 'get_live_categories',
        type: 'live tv');

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    List<dynamic> liveTvData = await getVideoCategoriesOrData(
        url: url,
        userName: userName,
        password: password,
        action: 'get_live_streams',
        type: 'live tv');

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    var liveTvArgument = {
      'liveTvCategories': liveTvCategories,
      'liveTvData': liveTvData
    };

    final returnedLiveTvData =
        await compute(getAllDataService.getLiveTvDataIsolate, liveTvArgument);

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 2;

    liveTvDetailAllData.value = returnedLiveTvData['liveTvDetailData'];

    liveTvDetailAllDataCopyMap = {};

    liveTvDetailAllData.forEach((key, value) {
      liveTvDetailAllDataCopyMap[key] =
          List.from(value); // create a copy of the list
    });

    oldLiveTvDetailAllData = {};

    oldLiveTvDetailAllData = returnedLiveTvData['liveTvDetailData'];

    liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;

    liveTvDetailDataUpdated.value = true;

    gettingLiveTvData.value = false;

    if (type == 'firstTime' || type == 'forceRefresh') {
      gotLiveTvData.value = true;
    }

    saveProfileData();
  }

  getEpgDetailData({url, userName, password, required type}) async {
    epgDetailDataUpdated.value = false;

    dynamic epgResponse = await getEpgData(
      url: url,
      userName: userName,
      password: password,
    );

    var epgArgument = {
      'epgResponse': epgResponse,
    };

    final returnedEpgData =
        await compute(getAllDataService.getEpgDataIsolate, epgArgument);

    epgData.value = returnedEpgData['epgData'];

    epgDetailDataUpdated.value = true;

    saveProfileData(type: type);
  }

  Future<dynamic> getVideoCategoriesOrData(
      {url, userName, password, action, type}) async {
    final dio = Dio();

    try {
      print('\n📡 ===== API CALL: $action =====');
      print('🔗 URL: $url/player_api.php?username=$userName&password=$password&action=$action');
      final response = await dio.get(
        '$url/player_api.php?',
        queryParameters: {
          'username': userName,
          'password': password,
          'action': action,
          'limit': '1000', 
        },
        options: Options(
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      print("response = $response");

      if (type == "movies") {
        movieLinearProgressValue.value = movieLinearProgressValue.value + 1;
      } else if (type == "series") {
        seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;
      } else if (type == "live tv") {
        liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;
      }

      if (response.statusCode == 200) {
        if (!_isXtreamAuthSuccess(response.data)) {
          if (response.data is Map) {
            final accountState = _resolveXtreamAccountState(
              AccountDetailModel.fromJson(
                Map<String, dynamic>.from(response.data),
              ),
            );
            _logXtream('Data fetch auth failure', details: {
              'action': action,
              'issue': accountState.type.name,
              'message': accountState.message,
            });
            if (accountState.type == XtreamAccountIssueType.accountInUse) {
              showToast(
                title:
                    'Account already in use (${currentXtreamConnectionSummary()}). Stop playback on the other device and retry.',
                type: "Error",
              );
            } else {
              showToast(title: accountState.message, type: "Error");
            }
          }
          if (type == "movies") {
            movieLinearProgressValue.value = movieLinearProgressValue.value + 3;
          } else if (type == "series") {
            seriesLinearProgressValue.value = seriesLinearProgressValue.value + 3;
          } else if (type == "live tv") {
            liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 3;
          }
          _handleInvalidApiCredentials();
          return [];
        }

        if (type == "movies") {
          movieLinearProgressValue.value = movieLinearProgressValue.value + 1;
        } else if (type == "series") {
          seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;
        } else if (type == "live tv") {
          liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;
        }

        var data;

        if (action == "get_vod_streams") {
          data = response.data;
          if (data is! List) {
            return [];
          }
          data.sort(
              (a, b) => int.parse(b['added']).compareTo(int.parse(a['added'])));
        } else if (action == "get_series") {
          data = response.data;
          if (data is! List) {
            return [];
          }
          data.sort((a, b) => int.parse(b['last_modified'])
              .compareTo(int.parse(a['last_modified'])));
        } else {
          data = response.data;
        }

        if (data is! List) {
          return [];
        }

        if (type == "movies") {
          movieLinearProgressValue.value = movieLinearProgressValue.value + 1;
        } else if (type == "series") {
          seriesLinearProgressValue.value = seriesLinearProgressValue.value + 1;
        } else if (type == "live tv") {
          liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 1;
        }

        return data;
      } else {
        if (type == "movies") {
          movieLinearProgressValue.value = movieLinearProgressValue.value + 3;
        } else if (type == "series") {
          seriesLinearProgressValue.value = seriesLinearProgressValue.value + 3;
        } else if (type == "live tv") {
          liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 3;
        }
        return [];
      }
    } on DioException catch (e) {
      if (type == "movies") {
        movieLinearProgressValue.value = movieLinearProgressValue.value + 3;
      } else if (type == "series") {
        seriesLinearProgressValue.value = seriesLinearProgressValue.value + 3;
      } else if (type == "live tv") {
        liveTvLinearProgressValue.value = liveTvLinearProgressValue.value + 3;
      }
      debugPrint("Error = ${e.toString()}");
      return [];
    }
  }

  Future<dynamic> getEpgData({url, userName, password}) async {
    final dio = Dio();

    try {
      final response = await dio.get(
        '$url/xmltv.php?',
        queryParameters: {
          'username': "$userName",
          'password': "$password",
        },
      );

      if (response.statusCode == 200) {
        return response.data;
      } else {
        return "";
      }
    } on DioException catch (e) {
      debugPrint(e.toString());
      return "";
    }
  }

  /// Fetch EPG data from an external XMLTV URL (for M3U logins)
  Future<void> getEpgFromExternalUrl({required String epgUrl}) async {
    if (epgUrl.isEmpty) return;
    
    epgDetailDataUpdated.value = false;
    final dio = Dio();

    try {
      final response = await dio.get(
        epgUrl,
        options: Options(
          headers: {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
          },
        ),
      );

      if (response.statusCode == 200) {
        var epgArgument = {
          'epgResponse': response.data,
        };

        final returnedEpgData =
            await compute(getAllDataService.getEpgDataIsolate, epgArgument);

        epgData.value = returnedEpgData['epgData'];
        epgDetailDataUpdated.value = true;
        
        debugPrint('[EPG] Successfully loaded EPG from external URL');
        saveProfileData(type: 'notFirstTime');
      }
    } on DioException catch (e) {
      debugPrint('[EPG] Error fetching external EPG: $e');
    }
  }

  saveProfileData({type}) async {
    var profilesBox = Hive.box<UserProfileDataModel>('profiles');

    final profileData = UserProfileDataModel(
        name: userProfileInformation.value!.name,
        userName: userProfileInformation.value!.userName,
        password: userProfileInformation.value!.password,
        url: userProfileInformation.value!.url,
        loginType: userProfileInformation.value!.loginType,
        fullUrl: userProfileInformation.value!.fullUrl,
        date: DateTime.now(),
        loginStatus: true,
        liveTvDetailData: liveTvDetailAllData,
        movieDetailData: moviesDetailAllData,
        seriesDetailData: seriesDetailAllData,
        latestMovieData: latestMoviesData,
        latestSeriesData: latestSeriesData,
        epgData: epgData,
        m3uResponse: userProfileInformation.value!.m3uResponse);

    var index = profilesBox.values.toList().indexWhere(
        (element) => element.name == userProfileInformation.value!.name);

    await profilesBox.putAt(index, profileData).then((value) {
      profilesBox.compact();
      userProfileInformation.value = profileData;
      if (type == "forceRefresh") {
        if (movieDetailDataUpdated.value == true &&
            seriesDetailDataUpdated.value == true &&
            liveTvDetailDataUpdated.value == true &&
            epgDetailDataUpdated.value == true) {
          Future.delayed(
            const Duration(seconds: 1),
            () {
              if (connectivityViewModel.internetConnectivity.value) {
                showToast(
                    title: AppStrings.dataUpdatedSuccessfullyS,
                    type: "Success");
              } else {
                didNotGetAllDataDialog();
              }
            },
          );
        }
      }
    });
  }

  checkLoginUser() async {
    var profilesBox = Hive.box<UserProfileDataModel>('profiles');

    if (profilesBox.isNotEmpty) {
      UserProfileDataModel? profileModel;
      int? profileIndex = -1;
      for (int i = 0; i < profilesBox.keys.length; i++) {
        profileModel = profilesBox.getAt(i);
        if (profileModel!.loginStatus) {
          profileIndex = i;
          break;
        }
      }

      if (profileIndex! >= 0) {
        userProfileInformation.value = profileModel!;

        Connectivity().checkConnectivity().then((result) async {
          if (result.contains(ConnectivityResult.none)) {
            loginStatus.value = false;
          } else {
            moviesDetailAllData.value = profileModel!.movieDetailData;
            latestMoviesData.value = profileModel.latestMovieData;
            seriesDetailAllData.value = profileModel.seriesDetailData;
            latestSeriesData.value = profileModel.latestSeriesData;
            liveTvDetailAllData.value = profileModel.liveTvDetailData;

            oldMoviesDetailAllData = profileModel.movieDetailData;
            oldSeriesDetailAllData = profileModel.seriesDetailData;
            oldLiveTvDetailAllData = profileModel.liveTvDetailData;

            epgData.value = profileModel.epgData;

            moviesDetailAllDataCopyMap = {};
            seriesDetailAllDataCopyMap = {};
            liveTvDetailAllDataCopyMap = {};

            moviesDetailAllData.forEach((key, value) {
              moviesDetailAllDataCopyMap[key] =
                  List.from(value); // create a copy of the list
            });

            seriesDetailAllData.forEach((key, value) {
              seriesDetailAllDataCopyMap[key] =
                  List.from(value); // create a copy of the list
            });

            liveTvDetailAllData.forEach((key, value) {
              liveTvDetailAllDataCopyMap[key] =
                  List.from(value); // create a copy of the list
            });

            loginStatus.value = true;
          }
        });
      } else {
        loginStatus.value = false;
      }
    }
  }

  checkLoginStatus(context) async {
    var box = await Hive.box<UserProfileDataModel>('profiles');

    if (box.isNotEmpty) {
      if (loginStatus.value) {
        Get.offAllNamed(Routes.dashboardView, arguments: "SplashScreen");
      } else {
        Get.offAllNamed(Routes.profileView, arguments: ['From Splash', '']);
      }
    } else {
      Get.offAllNamed(Routes.onboardView);
      //Get.offAllNamed(Routes.authMainView ,arguments: {'showBackButton':false});
    }
  }

  /// Build movie/series stream URL with iOS compatibility
  /// Returns a list of URLs to try in order (primary, fallback)
  List<String> buildMovieStreamUrls({required String streamId, String? extension}) {
    var safeExt = (extension == null || extension.toString().isEmpty || extension.toString() == "null") ? "mp4" : extension;
    String baseUrl = "${userProfileInformation.value!.url}/movie/${userProfileInformation.value!.userName}/${userProfileInformation.value!.password}/$streamId";
    
    List<String> urls = [];
    
    // iOS doesn't support MKV natively - try MP4 first, then original
    if (Platform.isIOS && safeExt.toLowerCase() == 'mkv') {
      // Try MP4 transcoding first (many Xtream servers support this)
      urls.add("$baseUrl.mp4");
      // Fallback to original MKV (will likely fail but worth trying)
      urls.add("$baseUrl.$safeExt");
      debugPrint('[LoginViewModel] iOS MKV detected - will try: ${urls.join(" -> ")}');
    } else {
      urls.add("$baseUrl.$safeExt");
      debugPrint('[LoginViewModel] Movie URL: ${urls.first}');
    }
    
    return urls;
  }
  
  /// Convenience method that returns just the primary URL
  String buildMovieStreamUrl({required String streamId, String? extension}) {
    return buildMovieStreamUrls(streamId: streamId, extension: extension).first;
  }

  String buildStreamUrl({required String streamId, String? m3uPlayUrl, required String streamType}) {
    final settingsViewModel = Get.find<SettingsViewModel>();
    
    debugPrint('[LoginViewModel] buildStreamUrl - streamId: $streamId, m3uPlayUrl: $m3uPlayUrl, streamType: $streamType');
    debugPrint('[LoginViewModel] loginType: ${userProfileInformation.value!.loginType}');
    
    if (userProfileInformation.value!.loginType != "api") {
      String url = m3uPlayUrl ?? "";
      // On iOS, try to convert MKV URLs to HLS if using Xtream Codes format
      if (Platform.isIOS && url.toLowerCase().endsWith('.mkv')) {
        // Try HLS format instead of MKV for iOS compatibility
        String hlsUrl = url.replaceAll(RegExp(r'\.mkv$', caseSensitive: false), '.m3u8');
        debugPrint('[LoginViewModel] iOS: Converting MKV to HLS: $hlsUrl');
        return hlsUrl;
      }
      debugPrint('[LoginViewModel] Using M3U URL: $url');
      return url;
    }
    
    // Build base URL components
    String serverUrl = userProfileInformation.value!.url!;
    String userName = userProfileInformation.value!.userName!;
    String password = userProfileInformation.value!.password!;
    
    if (streamType == "live tv") {
      // Xtream Codes live TV URL format: http://host:port/live/user/pass/streamId.ext
      // The /live/ prefix is REQUIRED for live streams
      String format = settingsViewModel.selectedStreamFormat.value;
      debugPrint('[LoginViewModel] Stream format selected: $format');
      
      String liveBaseUrl = "$serverUrl/live/$userName/$password/$streamId";
      
      if (format == "ts") {
        String finalUrl = "$liveBaseUrl.ts";
        debugPrint('[LoginViewModel] Built live URL with .ts: $finalUrl');
        return finalUrl;
      } else if (format == "m3u8") {
        String finalUrl = "$liveBaseUrl.m3u8";
        debugPrint('[LoginViewModel] Built live URL with .m3u8: $finalUrl');
        return finalUrl;
      } else {
        // Default to HLS (.m3u8) for better compatibility and adaptive bitrate
        String finalUrl = "$liveBaseUrl.m3u8";
        debugPrint('[LoginViewModel] Built live URL (default HLS): $finalUrl');
        return finalUrl;
      }
    }
    
    // For movies/series: http://host:port/movie|series/user/pass/streamId.ext
    String baseUrl = "$serverUrl/$userName/$password/$streamId";
    
    // For iOS: Use HLS format for movies/series to avoid MKV compatibility issues
    // Xtream Codes API supports requesting different formats via extension
    if (Platform.isIOS && (streamType == "movies" || streamType == "series")) {
      String hlsUrl = "$baseUrl.m3u8";
      debugPrint('[LoginViewModel] iOS: Using HLS format for $streamType: $hlsUrl');
      return hlsUrl;
    }
    
    debugPrint('[LoginViewModel] Built base URL: $baseUrl');
    return baseUrl;
  }

  checkDateTime(startDateTimeStr, endDateTimeStr) {
    DateTime now = DateTime.now();

    if (startDateTimeStr != null && endDateTimeStr != null) {
      if (startDateTimeStr.toString().startsWith('-') ||
          endDateTimeStr.toString().startsWith('-')) {
        return false;
      } else {
        try {
          String dateWithStart = startDateTimeStr.substring(0, 8) +
              'T' +
              startDateTimeStr.substring(8);
          DateTime startDateTime = DateTime.parse(dateWithStart);

          String dateWithEnd = endDateTimeStr.substring(0, 8) +
              'T' +
              endDateTimeStr.substring(8);
          DateTime endDateTime = DateTime.parse(dateWithEnd);

          bool isWithinRange =
              now.isAfter(startDateTime) && now.isBefore(endDateTime) ||
                  now == startDateTime ||
                  now == endDateTime;

          if (isWithinRange) {
            return true;
          } else {
            return false;
          }
        } catch (e) {
          return false;
        }
      }
    }
  }

  checkDateTimeNew(startDateTimeStr, startDateTimeRange, endDateTimeRange) {
    DateTime now2 = DateTime.now();
    String startTime =
        "${now2.year}-${now2.month}-${now2.day} $startDateTimeRange";
    DateFormat format = DateFormat("yyyy-M-d HH:mm");
    DateTime datetimeS = format.parse(startTime);
    String endTime = "${now2.year}-${now2.month}-${now2.day} $endDateTimeRange";
    DateTime datetimeE = format.parse(endTime);
    String dateWithStart =
        startDateTimeStr.substring(0, 8) + 'T' + startDateTimeStr.substring(8);
    DateTime startDateTime = DateTime.parse(dateWithStart).toLocal();

    if (startDateTime.isAfter(datetimeS) && startDateTime.isBefore(datetimeE)) {
      print("Current time is between start time and end time.");
      return true;
    } else {
      print("Current time is NOT between start time and end time.");
      return false;
    }
  }

  checkDateTimeCurrent(startDateTimeRange, endDateTimeRange) {
    DateTime now2 = DateTime.now();
    String startTime =
        "${now2.year}-${now2.month}-${now2.day} $startDateTimeRange";
    DateFormat format = DateFormat("yyyy-M-d HH:mm");
    DateTime datetimeS = format.parse(startTime);
    String endTime = "${now2.year}-${now2.month}-${now2.day} $endDateTimeRange";
    DateTime datetimeE = format.parse(endTime);

    if (now2.isAfter(datetimeS) && now2.isBefore(datetimeE)) {
      print("Current time is between start time and end time.");
      return true;
    } else {
      print("Current time is NOT between start time and end time.");
      return false;
    }
  }

  resetTextControllerValue() {
    fullNameTextEditingController!.clear();
    usernameTextEditingController!.clear();
    passwordTextEditingController!.clear();
    hostUrlTextEditingController!.clear();
    m3uUrlTextEditingController!.clear();
    epgUrlTextEditingController!.clear();
  }

  resetAllControllerValue() {
    fullNameTextEditingController!.clear();
    usernameTextEditingController!.clear();
    passwordTextEditingController!.clear();
    hostUrlTextEditingController!.clear();
    m3uUrlTextEditingController!.clear();
    epgUrlTextEditingController!.clear();
    movieDetailDataUpdated.value = false;
    seriesDetailDataUpdated.value = false;
    liveTvDetailDataUpdated.value = false;
    epgDetailDataUpdated.value = false;
    moviesDetailAllData.clear();
    oldMoviesDetailAllData = {};
    moviesDetailAllDataCopyMap = {};
    latestMoviesData.clear();
    seriesDetailAllData.clear();
    seriesDetailAllDataCopyMap = {};
    oldSeriesDetailAllData = {};
    latestSeriesData.clear();
    liveTvDetailAllData.clear();
    oldLiveTvDetailAllData = {};
    liveTvDetailAllDataCopyMap = {};
    liveTvEpgData.clear();
    epgData.clear();
    movieHaveData.value = 0;
    seriesHaveData.value = 0;
    selectedSeasonIndex.value = 0;
    seasonList.clear();
    movieLinearProgressValue.value = 0;
    seriesLinearProgressValue.value = 0;
    liveTvLinearProgressValue.value = 0;
    gettingMoviesData.value = false;
    gotMoviesData.value = false;
    gettingLiveTvData.value = false;
    gotLiveTvData.value = false;
    gettingSeriesData.value = false;
    gotSeriesData.value = false;
  }

  resetDataControllerValue() {
    fullNameTextEditingController!.clear();
    usernameTextEditingController!.clear();
    passwordTextEditingController!.clear();
    hostUrlTextEditingController!.clear();
    m3uUrlTextEditingController!.clear();
    epgUrlTextEditingController!.clear();
    moviesDetailAllData.clear();
    latestMoviesData.clear();
    seriesDetailAllData.clear();
    latestSeriesData.clear();
    liveTvDetailAllData.clear();
    oldLiveTvDetailAllData.clear();
    oldSeriesDetailAllData.clear();
    oldMoviesDetailAllData.clear();
    moviesDetailAllDataCopyMap.clear();
    seriesDetailAllDataCopyMap.clear();
    liveTvDetailAllDataCopyMap.clear();
    liveTvEpgData.clear();
  }

  getEpgByChannelId(String? epgChannelId) {
    if (epgChannelId == null || epgChannelId.isEmpty) return null;

    if (epgData.containsKey(epgChannelId)) {
      var programs = epgData[epgChannelId];
      if (programs is List && programs.isNotEmpty) {
        for (var program in programs) {
          if (checkDateTime(program['start'], program['stop'])) {
            return (
              title: program['title'] as String?,
              start: program['start'] as String?,
              stop: program['stop'] as String?,
            );
          }
        }
      }
    }
    return null;
  }
}
