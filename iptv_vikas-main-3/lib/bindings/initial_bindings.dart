import 'package:get/get.dart';

import 'package:quick_iptv_player/services/ad_service.dart';
import 'package:quick_iptv_player/services/app_lovin_ads_service.dart';
import 'package:quick_iptv_player/services/airplay_service.dart';
import 'package:quick_iptv_player/services/revenuecat_service.dart';
import '../view_models/connectivity_view_model.dart';
import '../view_models/dashboard_view_model.dart';
import '../view_models/detail_view_model.dart';
import '../view_models/favorite_view_model.dart';
import '../view_models/firebase_event_view_model.dart';
import '../view_models/login_view_model.dart';
import '../view_models/multi_screen_view_model.dart';
import '../view_models/premium_view_model.dart';
import '../view_models/search_view_model.dart';
import '../view_models/settings_view_model.dart';
import '../view_models/user_account_detail_model.dart';
import '../view_models/video_player_view_model.dart';
import '../services/cast_service.dart';

class InitialBinding implements Bindings {
  @override
  void dependencies() {
    Get.put<LoginViewModel>(LoginViewModel());
    Get.put<CastService>(CastService());
    Get.put<AirPlayService>(AirPlayService());
    Get.put<UserAccountDetailViewModel>(UserAccountDetailViewModel());
    Get.put<DashboardViewModel>(DashboardViewModel());
    Get.put<SettingsViewModel>(SettingsViewModel());
    Get.put<SearchViewModel>(SearchViewModel());
    Get.put<DetailViewModel>(DetailViewModel());
    Get.put<VideoPlayerViewModel>(VideoPlayerViewModel());
    Get.put<FavoriteViewModel>(FavoriteViewModel());
    Get.put<ConnectivityViewModel>(ConnectivityViewModel());
    Get.put<RevenueCatService>(RevenueCatService(), permanent: true);
    Get.put<PremiumViewModel>(PremiumViewModel());
    Get.put<FirebaseEventViewModel>(FirebaseEventViewModel());
    Get.put<MultiScreenViewModel>(MultiScreenViewModel());
    Get.put<AdService>(AdService());
    Get.put<AppLovinAdsService>(AppLovinAdsService());
  }
}
