import 'dart:io';
import 'package:applovin_max/applovin_max.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../view_models/premium_view_model.dart';

class InterstitialAdManager {
  static const String _interstitialAdUnitIdAndroid = "YOUR_INTERSTITIAL_ANDROID_ID";
  static const String _interstitialAdUnitIdIos = "YOUR_INTERSTITIAL_IOS_ID";

  static int _retryAttempt = 0;

  static void initialize() {
    final PremiumViewModel premiumViewModel = Get.find();
    if (premiumViewModel.removeAds.value) return;

    AppLovinMAX.setInterstitialListener(
      InterstitialListener(
        onAdLoadedCallback: (ad) {
          _retryAttempt = 0;
          debugPrint('Interstitial ad loaded: ${ad.adUnitId}');
        },
        onAdLoadFailedCallback: (adUnitId, error) {
          _retryAttempt++;
          debugPrint('Interstitial ad failed to load: ${error.message}');
        },
        onAdDisplayedCallback: (ad) {
          debugPrint('Interstitial ad displayed');
        },
        onAdDisplayFailedCallback: (ad, error) {
          _retryAttempt++;
          debugPrint('Interstitial ad failed to display: ${error.message}');
          loadInterstitial();
        },
        onAdClickedCallback: (ad) {
          debugPrint('Interstitial ad clicked');
        },
        onAdHiddenCallback: (ad) {
          debugPrint('Interstitial ad hidden');
          loadInterstitial();
        },
      ),
    );

    loadInterstitial();
  }

  static void loadInterstitial() {
    final PremiumViewModel premiumViewModel = Get.find();
    if (premiumViewModel.removeAds.value) return;

    if (_retryAttempt > 3) {
      debugPrint('Interstitial retry limit reached');
      return;
    }

    String adUnitId = Platform.isAndroid ? _interstitialAdUnitIdAndroid : _interstitialAdUnitIdIos;
    AppLovinMAX.loadInterstitial(adUnitId);
  }

  static Future<void> showInterstitial() async {
    final PremiumViewModel premiumViewModel = Get.find();
    if (premiumViewModel.removeAds.value) return;

    String adUnitId = Platform.isAndroid ? _interstitialAdUnitIdAndroid : _interstitialAdUnitIdIos;
    bool isReady = await AppLovinMAX.isInterstitialReady(adUnitId) ?? false;
    if (isReady) {
      AppLovinMAX.showInterstitial(adUnitId);
    } else {
      loadInterstitial();
    }
  }
}
