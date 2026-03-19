import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';
import '../view_models/premium_view_model.dart';

class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({
    super.key,
    this.height = 250,
    this.variant = AdNativeTemplateVariant.small,
    this.placement = 'feed',
  });

  final double height;
  final AdNativeTemplateVariant variant;
  final String placement;

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  final PremiumViewModel _premiumViewModel = Get.find<PremiumViewModel>();
  final AdService _adService = Get.find<AdService>();

  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _loadNativeAd();
  }

  void _loadNativeAd() {
    if (_premiumViewModel.removeAds.value || !_adService.canRequestAds) {
      return;
    }

    _nativeAd = _adService.createNativeAd(
      variant: widget.variant,
      placement: widget.placement,
      onLoaded: () {
        if (!mounted) {
          return;
        }
        setState(() {
          _isLoaded = true;
          _loadFailed = false;
        });
      },
      onFailed: (_) {
        if (!mounted) {
          return;
        }
        setState(() {
          _isLoaded = false;
          _loadFailed = true;
        });
      },
    );
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_premiumViewModel.removeAds.value ||
        _loadFailed ||
        !_isLoaded ||
        _nativeAd == null) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      height: widget.height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
      ),
      child: AdWidget(ad: _nativeAd!),
    );
  }
}
