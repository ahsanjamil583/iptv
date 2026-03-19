import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/analytics_service.dart';
import '../view_models/premium_view_model.dart';

enum AdBannerPlacement {
  dashboardBottom,
}

enum AdNativeTemplateVariant {
  small,
  large,
}

class AdService extends GetxService {
  static AdService get to => Get.find<AdService>();

  static const String _debugBannerAdUnitId =
      'ca-app-pub-3940256099942544/9214589741';
  static const String _debugInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _debugNativeAdUnitId =
      'ca-app-pub-3940256099942544/2247696110';

  static const String _androidBannerAdUnitId =
      String.fromEnvironment('ADMOB_ANDROID_BANNER_ID');
  static const String _iosBannerAdUnitId =
      String.fromEnvironment('ADMOB_IOS_BANNER_ID');
  static const String _androidInterstitialAdUnitId =
      String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL_ID');
  static const String _iosInterstitialAdUnitId =
      String.fromEnvironment('ADMOB_IOS_INTERSTITIAL_ID');
  static const String _androidNativeAdUnitId =
      String.fromEnvironment('ADMOB_ANDROID_NATIVE_ID');
  static const String _iosNativeAdUnitId =
      String.fromEnvironment('ADMOB_IOS_NATIVE_ID');

  final RxBool isInitialized = false.obs;
  final RxBool isInterstitialReady = false.obs;

  InterstitialAd? _interstitialAd;
  DateTime? _lastInterstitialShownAt;
  int _actionCountSinceLastInterstitial = 0;
  bool _firstOpenComplete = false;
  bool _initializing = false;

  static const Duration interstitialCooldown = Duration(minutes: 3);
  static const int interstitialActionThreshold = 4;
  static const Duration bannerRefreshInterval = Duration(seconds: 60);

  PremiumViewModel? get _premiumViewModelOrNull =>
      Get.isRegistered<PremiumViewModel>()
          ? Get.find<PremiumViewModel>()
          : null;

  Future<AdService> init() async {
    if (_initializing || isInitialized.value) {
      return this;
    }

    _initializing = true;
    try {
      await MobileAds.instance.initialize();
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          testDeviceIds: kDebugMode ? <String>[] : null,
        ),
      );
      isInitialized.value = true;
      _preloadInterstitial();
    } catch (error, stackTrace) {
      debugPrint('[AdService] Initialization failed: $error');
      await AnalyticsService().logError(
        name: 'admob_initialize_failed',
        message: error.toString(),
        stackTrace: stackTrace,
      );
    } finally {
      _initializing = false;
    }

    return this;
  }

  void markFirstOpenCompleted() {
    _firstOpenComplete = true;
  }

  bool get adsEnabled => !(_premiumViewModelOrNull?.removeAds.value ?? false);

  String get bannerAdUnitId {
    if (Platform.isIOS) {
      return _resolveAdUnitId(_iosBannerAdUnitId, _debugBannerAdUnitId);
    }
    return _resolveAdUnitId(_androidBannerAdUnitId, _debugBannerAdUnitId);
  }

  String get interstitialAdUnitId {
    if (Platform.isIOS) {
      return _resolveAdUnitId(
        _iosInterstitialAdUnitId,
        _debugInterstitialAdUnitId,
      );
    }
    return _resolveAdUnitId(
      _androidInterstitialAdUnitId,
      _debugInterstitialAdUnitId,
    );
  }

  String get nativeAdUnitId {
    if (Platform.isIOS) {
      return _resolveAdUnitId(_iosNativeAdUnitId, _debugNativeAdUnitId);
    }
    return _resolveAdUnitId(_androidNativeAdUnitId, _debugNativeAdUnitId);
  }

  bool get canRequestAds =>
      adsEnabled &&
      isInitialized.value &&
      bannerAdUnitId.isNotEmpty &&
      nativeAdUnitId.isNotEmpty;

  bool get canShowInterstitial =>
      adsEnabled &&
      isInitialized.value &&
      _firstOpenComplete &&
      _interstitialAd != null &&
      isInterstitialReady.value &&
      (_lastInterstitialShownAt == null ||
          DateTime.now().difference(_lastInterstitialShownAt!) >=
              interstitialCooldown) &&
      _actionCountSinceLastInterstitial >= interstitialActionThreshold;

  Future<BannerAd?> createAdaptiveBannerAd({
    required BuildContext context,
    required AdBannerPlacement placement,
  }) async {
    if (!canRequestAds) {
      return null;
    }

    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width.truncate();
    final AnchoredAdaptiveBannerAdSize? size =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (size == null) {
      return null;
    }

    final bannerAd = BannerAd(
      adUnitId: bannerAdUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdImpression: (Ad ad) {
          AnalyticsService().logAdImpression(
            adType: 'banner',
            placement: placement.name,
          );
        },
        onAdClicked: (Ad ad) {
          AnalyticsService().logAdClick(
            adType: 'banner',
            placement: placement.name,
          );
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
          debugPrint('[AdService] Banner load failed: ${error.message}');
        },
      ),
    );

    await bannerAd.load();
    return bannerAd;
  }

  NativeAd createNativeAd({
    required AdNativeTemplateVariant variant,
    required String placement,
    VoidCallback? onLoaded,
    ValueChanged<LoadAdError>? onFailed,
  }) {
    final nativeAd = NativeAd(
      adUnitId: nativeAdUnitId,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (Ad ad) {
          onLoaded?.call();
        },
        onAdImpression: (Ad ad) {
          AnalyticsService().logAdImpression(
            adType: 'native',
            placement: placement,
          );
        },
        onAdClicked: (Ad ad) {
          AnalyticsService().logAdClick(
            adType: 'native',
            placement: placement,
          );
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
          onFailed?.call(error);
          debugPrint('[AdService] Native load failed: ${error.message}');
        },
      ),
      nativeTemplateStyle: _nativeTemplateStyle(variant),
    );
    nativeAd.load();
    return nativeAd;
  }

  Future<void> maybeShowInterstitial({
    required String placement,
    required VoidCallback onContinue,
  }) async {
    _actionCountSinceLastInterstitial++;
    if (!canShowInterstitial) {
      onContinue();
      if (_interstitialAd == null) {
        _preloadInterstitial();
      }
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      onContinue();
      _preloadInterstitial();
      return;
    }

    isInterstitialReady.value = false;
    _interstitialAd = null;

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdShowedFullScreenContent: (InterstitialAd ad) {
        AnalyticsService().logAdImpression(
          adType: 'interstitial',
          placement: placement,
        );
      },
      onAdClicked: (InterstitialAd ad) {
        AnalyticsService().logAdClick(
          adType: 'interstitial',
          placement: placement,
        );
      },
      onAdDismissedFullScreenContent: (InterstitialAd ad) {
        ad.dispose();
        _lastInterstitialShownAt = DateTime.now();
        _actionCountSinceLastInterstitial = 0;
        _preloadInterstitial();
        onContinue();
      },
      onAdFailedToShowFullScreenContent: (
        InterstitialAd ad,
        AdError error,
      ) {
        ad.dispose();
        _preloadInterstitial();
        onContinue();
      },
    );

    await ad.show();
  }

  void _preloadInterstitial() {
    if (!adsEnabled || interstitialAdUnitId.isEmpty) {
      return;
    }

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd?.dispose();
          _interstitialAd = ad;
          isInterstitialReady.value = true;
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd = null;
          isInterstitialReady.value = false;
          debugPrint('[AdService] Interstitial load failed: ${error.message}');
        },
      ),
    );
  }

  NativeTemplateStyle _nativeTemplateStyle(AdNativeTemplateVariant variant) {
    final isSmall = variant == AdNativeTemplateVariant.small;
    return NativeTemplateStyle(
      templateType: isSmall ? TemplateType.small : TemplateType.medium,
      mainBackgroundColor: const Color(0xFF151E2D),
      cornerRadius: 14,
      callToActionTextStyle: NativeTemplateTextStyle(
        backgroundColor: const Color(0xFF1FC7D4),
        textColor: Colors.white,
        style: NativeTemplateFontStyle.bold,
        size: isSmall ? 12 : 14,
      ),
      primaryTextStyle: NativeTemplateTextStyle(
        textColor: Colors.white,
        style: NativeTemplateFontStyle.bold,
        size: isSmall ? 14 : 16,
      ),
      secondaryTextStyle: NativeTemplateTextStyle(
        textColor: const Color(0xFFB0B7C3),
        style: NativeTemplateFontStyle.normal,
        size: isSmall ? 11 : 13,
      ),
      tertiaryTextStyle: NativeTemplateTextStyle(
        textColor: const Color(0xFF7E8796),
        style: NativeTemplateFontStyle.normal,
        size: isSmall ? 10 : 12,
      ),
    );
  }

  String _resolveAdUnitId(String releaseValue, String debugValue) {
    if (releaseValue.isNotEmpty) {
      return releaseValue;
    }
    return kDebugMode ? debugValue : '';
  }

  @override
  void onClose() {
    _interstitialAd?.dispose();
    super.onClose();
  }
}
