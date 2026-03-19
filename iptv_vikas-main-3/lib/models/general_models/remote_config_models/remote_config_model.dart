import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class Parameters {
  Parameters({
    required this.splashInterstitialAdUnit,
    required this.internalInterstitialAdUnit,
    required this.homeNativeAdUnit,
    required this.detailNativeAdUnit,
    required this.appOpenAdUnit,

    required this.homeInterstitialAdShowCount,
    required this.splashInterstitialAdControl,
    required this.internalInterstitialAdControl,
    required this.playerBackInterstitialAdControl,
    required this.homeNativeAdControl,
    required this.detailsNativeAdControl,
    required this.onBoardNativeAdControl,
    required this.appOpenAdControl,
  });

  final String splashInterstitialAdUnit;
  final String internalInterstitialAdUnit;
  final String homeNativeAdUnit;
  final String detailNativeAdUnit;
  final String appOpenAdUnit;

  final String homeInterstitialAdShowCount;

  final bool splashInterstitialAdControl;
  final bool internalInterstitialAdControl;
  final bool playerBackInterstitialAdControl;
  final bool homeNativeAdControl;
  final bool detailsNativeAdControl;
  final bool onBoardNativeAdControl;
  final bool appOpenAdControl;

  factory Parameters.fromJson(FirebaseRemoteConfig configValue) => kDebugMode
      ? Parameters(

    // splashInterstitialAdUnit:  configValue.getString("splash_interstitial_ad_id"),
    // internalInterstitialAdUnit:  configValue.getString("internal_interstitial_ad_id"),
    // homeNativeAdUnit:  configValue.getString("home_native_ad_id"),
    // detailNativeAdUnit:  configValue.getString("details_native_ad_id"),
    // appOpenAdUnit: configValue.getString("app_open_ad_id"),

    splashInterstitialAdUnit: "ca-app-pub-3940256099942544/1033173712",
    internalInterstitialAdUnit: "ca-app-pub-3940256099942544/1033173712",
    homeNativeAdUnit: 'ca-app-pub-3940256099942544/2247696110',
    detailNativeAdUnit: 'ca-app-pub-3940256099942544/2247696110',
    appOpenAdUnit: 'ca-app-pub-3940256099942544/9257395921',


    splashInterstitialAdControl: true,
    homeInterstitialAdShowCount: "3",
    internalInterstitialAdControl: true,
    playerBackInterstitialAdControl: true,
    homeNativeAdControl: true,
    detailsNativeAdControl: true,
    onBoardNativeAdControl: true,
    appOpenAdControl: true,





  )
      : Parameters(

      splashInterstitialAdUnit:  configValue.getString("splash_interstitial_ad_id"),
      internalInterstitialAdUnit:  configValue.getString("internal_interstitial_ad_id"),
      homeNativeAdUnit:  configValue.getString("home_native_ad_id"),
      detailNativeAdUnit:  configValue.getString("details_native_ad_id"),
      appOpenAdUnit: configValue.getString("app_open_ad_id"),


      splashInterstitialAdControl: configValue.getBool("splash_interstitial_ad_control"),
      homeInterstitialAdShowCount: "3",
      internalInterstitialAdControl: configValue.getBool("internal_interstitial_ad_control"),
      playerBackInterstitialAdControl: configValue.getBool("playerback_interstitial_ad_control"),
      homeNativeAdControl: configValue.getBool("home_native_ad_control"),
      detailsNativeAdControl: configValue.getBool("details_native_ad_control"),
      onBoardNativeAdControl: configValue.getBool("on_board_native_ad_control"),
      appOpenAdControl: configValue.getBool("app_open_ad_control"),


  );
}
