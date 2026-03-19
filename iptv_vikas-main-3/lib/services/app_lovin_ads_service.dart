import 'dart:io';
import 'package:applovin_max/applovin_max.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../view_models/premium_view_model.dart';

class AppLovinAdsService extends GetxController {
  static AppLovinAdsService get to => Get.find();

  // Placeholder Keys - REPLACE WITH ACTUAL KEYS
  static const String _sdkKey = "YOUR_SDK_KEY_HERE";
  static const String _interstitialAdUnitIdAndroid =
      "YOUR_INTERSTITIAL_ANDROID_ID";
  static const String _interstitialAdUnitIdIos = "YOUR_INTERSTITIAL_IOS_ID";
  static const String _bannerAdUnitIdAndroid = "YOUR_BANNER_ANDROID_ID";
  static const String _bannerAdUnitIdIos = "YOUR_BANNER_IOS_ID";

  PremiumViewModel get premiumViewModel => Get.find<PremiumViewModel>();

  // ✅ Make these observable
  RxBool isInitialized = false.obs;
  RxBool isInterstitialReady = false.obs;

  DateTime? _lastInterstitialTime;
  final Duration _interstitialInterval = const Duration(minutes: 5);

  @override
  void onInit() {
    super.onInit();
    initializeAds();
  }

  bool get _hasPlaceholderIds {
    return _sdkKey == "YOUR_SDK_KEY_HERE" ||
        _interstitialAdUnitIdAndroid == "YOUR_INTERSTITIAL_ANDROID_ID" ||
        _interstitialAdUnitIdIos == "YOUR_INTERSTITIAL_IOS_ID" ||
        _bannerAdUnitIdAndroid == "YOUR_BANNER_ANDROID_ID" ||
        _bannerAdUnitIdIos == "YOUR_BANNER_IOS_ID";
  }

  Future<void> initializeAds() async {
    if (premiumViewModel.removeAds.value) return;
    if (_hasPlaceholderIds) {
      isInitialized.value = false;
      isInterstitialReady.value = false;
      debugPrint('[AppLovin] Disabled: placeholder ad IDs detected');
      return;
    }

    try {
      MaxConfiguration? configuration = await AppLovinMAX.initialize(_sdkKey);
      if (configuration != null) {
        isInitialized.value = true;
        debugPrint('[AppLovin] Initialized successfully');
        _setInterstitialCallbacks();
        _loadInterstitial();
      }
    } catch (e) {
      debugPrint('[AppLovin] Initialization error: $e');
    }
  }

  void _setInterstitialCallbacks() {
    AppLovinMAX.setInterstitialListener(
      InterstitialListener(
        onAdLoadedCallback: (_) {
          isInterstitialReady.value = true;
          debugPrint('[AppLovin] Interstitial loaded');
        },
        onAdLoadFailedCallback: (_, error) {
          isInterstitialReady.value = false;
          debugPrint('[AppLovin] Interstitial load failed: ${error.message}');
        },
        onAdDisplayedCallback: (_) {
          debugPrint('[AppLovin] Interstitial displayed');
        },
        onAdHiddenCallback: (_) {
          isInterstitialReady.value = false;
          _lastInterstitialTime = DateTime.now();
          _loadInterstitial();
        },
        onAdDisplayFailedCallback: (_, error) {
          isInterstitialReady.value = false;
          _loadInterstitial();
        },
        onAdClickedCallback: (_) {},
      ),
    );
  }

  void _loadInterstitial() {
    if (premiumViewModel.removeAds.value) return;
    if (_hasPlaceholderIds) return;
    AppLovinMAX.loadInterstitial(_getInterstitialId());
  }

  bool canShowInterstitial() {
    if (premiumViewModel.removeAds.value) return false;
    if (!isInterstitialReady.value) return false;
    if (_lastInterstitialTime == null) return true;
    return DateTime.now().difference(_lastInterstitialTime!) >=
        _interstitialInterval;
  }

  void showInterstitial() {
    if (_hasPlaceholderIds) {
      debugPrint('[AppLovin] Skipping interstitial, placeholder ID detected.');
      return;
    }
    if (canShowInterstitial()) {
      AppLovinMAX.showInterstitial(_getInterstitialId());
    }
  }

  String _getInterstitialId() {
    return Platform.isAndroid
        ? _interstitialAdUnitIdAndroid
        : _interstitialAdUnitIdIos;
  }

  String getBannerId() {
    if (_hasPlaceholderIds) {
      return '';
    }
    return Platform.isAndroid ? _bannerAdUnitIdAndroid : _bannerAdUnitIdIos;
  }
}
